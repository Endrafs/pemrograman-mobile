from __future__ import annotations

from conftest import admin_token, auth_headers, create_booking, register


def gql(client, query: str, variables: dict | None = None, token: str | None = None):
    headers = auth_headers(token) if token else {}
    response = client.post(
        "/graphql",
        json={"query": query, "variables": variables or {}},
        headers=headers,
    )
    assert response.status_code == 200, response.text
    body = response.json()
    assert "errors" not in body, body
    return body["data"]


def test_graphql_public_queries(client):
    data = gql(
        client,
        """
        {
          health
          settings { companyName accentColor dpPercentage bank { name } }
          buses { id name priceLabel photos { url } }
          destinations { name additionalPriceLabel }
        }
        """,
    )
    assert data["health"] == "ok"
    assert data["settings"]["companyName"] == "MyParwis"
    assert data["settings"]["accentColor"] == "#7C3AED"
    assert data["buses"][0]["priceLabel"] == "Rp1.000.000"
    assert data["destinations"][0]["name"] == "Bali"


def test_graphql_register_login_and_booking(client):
    registered = gql(
        client,
        """
        mutation($input: RegisterInput!) {
          register(input: $input) {
            message
            token
            user { email role }
          }
        }
        """,
        {
            "input": {
                "name": "GraphQL User",
                "email": "graphql@example.com",
                "phone": "081200000001",
                "password": "password123",
                "passwordConfirmation": "password123",
                "deviceName": "pytest-graphql",
            }
        },
    )["register"]
    assert registered["message"] == "Registrasi berhasil."
    assert registered["user"]["role"] == "customer"
    token = registered["token"]

    login = gql(
        client,
        """
        mutation($input: LoginInput!) {
          login(input: $input) { token user { email } }
        }
        """,
        {"input": {"email": "graphql@example.com", "password": "password123"}},
    )["login"]
    assert login["user"]["email"] == "graphql@example.com"

    me = gql(client, "{ me { email } }", token=token)
    assert me["me"]["email"] == "graphql@example.com"

    booking = gql(
        client,
        """
        mutation($input: BookingInput!) {
          createBooking(input: $input) {
            code
            status
            totalPrice
            dpAmount
            nextPaymentType
            bus { name }
            destination { name }
          }
        }
        """,
        {
            "input": {
                "busId": 1,
                "destinationId": 1,
                "startDate": "2031-02-10",
                "endDate": "2031-02-11",
                "pickupPoint": "Terminal Kampung Rambutan",
                "notes": "GraphQL booking",
            }
        },
        token=token,
    )["createBooking"]
    assert booking["status"] == "pending"
    assert booking["totalPrice"] == 2_500_000
    assert booking["dpAmount"] == 1_250_000
    assert booking["nextPaymentType"] == "dp"
    assert booking["bus"]["name"] == "Bus Nusantara"

    bookings = gql(client, "{ bookings { code status } }", token=token)
    assert bookings["bookings"][0]["code"] == booking["code"]

    cancelled = gql(
        client,
        """
        mutation($code: String!) {
          cancelBooking(code: $code) { status statusLabel }
        }
        """,
        {"code": booking["code"]},
        token=token,
    )["cancelBooking"]
    assert cancelled["status"] == "cancelled"


def test_graphql_midtrans_and_admin(client):
    customer = register(client, "graphql-midtrans@example.com")
    token = customer["token"]
    booking = create_booking(client, token)

    snap = gql(
        client,
        """
        mutation($code: String!) {
          createMidtransPayment(code: $code, type: "dp") {
            mode
            configured
            snapToken
            simulation
            payment { id status }
          }
        }
        """,
        {"code": booking["code"]},
        token=token,
    )["createMidtransPayment"]
    assert snap["mode"] == "simulation"
    assert snap["configured"] is False
    assert snap["snapToken"].startswith("SIMULATION-")
    assert snap["simulation"]["methods"][0]["id"] == "qris"

    simulated = gql(
        client,
        """
        mutation($code: String!, $paymentId: Int!) {
          simulateMidtransPayment(code: $code, paymentId: $paymentId, method: "qris") {
            payment { status }
            booking { status }
          }
        }
        """,
        {"code": booking["code"], "paymentId": snap["payment"]["id"]},
        token=token,
    )["simulateMidtransPayment"]
    assert simulated["payment"]["status"] == "approved"
    assert simulated["booking"]["status"] == "confirmed"

    admin = admin_token(client)
    dashboard = gql(
        client,
        """
        {
          adminDashboard {
            stats { totalBookings activeBookings revenue }
            recentBookings { code status }
          }
        }
        """,
        token=admin,
    )["adminDashboard"]
    assert dashboard["stats"]["totalBookings"] == 1
    assert dashboard["stats"]["revenue"] == 1_250_000
    assert dashboard["recentBookings"][0]["code"] == booking["code"]

    admin_bookings = gql(
        client,
        "{ adminBookings { code customer { name } } }",
        token=admin,
    )["adminBookings"]
    assert admin_bookings[0]["customer"]["name"] == "Pengguna Uji"


def test_graphql_requires_auth_and_admin(client):
    response = client.post(
        "/graphql",
        json={"query": "{ me { email } }"},
    )
    assert response.status_code == 200
    assert response.json()["errors"][0]["message"] == "Unauthenticated."

    customer = register(client, "graphql-customer@example.com")
    response = client.post(
        "/graphql",
        json={"query": "{ adminDashboard { stats { totalBookings } } }"},
        headers=auth_headers(customer["token"]),
    )
    assert response.status_code == 200
    assert response.json()["errors"][0]["message"] == "Akses hanya untuk admin."
