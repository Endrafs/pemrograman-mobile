from __future__ import annotations


def test_interactive_api_docs(client):
    docs = client.get("/docs")
    assert docs.status_code == 200
    assert "swagger-ui" in docs.text.lower()

    redoc = client.get("/redoc")
    assert redoc.status_code == 200
    assert "redoc" in redoc.text.lower()

    openapi = client.get("/openapi.json").json()
    assert openapi["info"]["title"] == "MyParwis"
    assert openapi["info"]["version"] == "1.0.0"
    assert "/api/buses" in openapi["paths"]
    assert "/api/bookings" in openapi["paths"]
    tags = {tag["name"] for tag in openapi["tags"]}
    assert tags == {"public", "auth", "bookings", "payments", "admin"}


def test_docs_aliases_and_graphql_ide(client):
    for alias, target in {
        "/api/docs": "/docs",
        "/api/redoc": "/redoc",
        "/api/openapi.json": "/openapi.json",
        "/api/graphiql": "/graphql",
        "/graphiql": "/graphql",
    }.items():
        response = client.get(alias, follow_redirects=False)
        assert response.status_code == 307, alias
        assert response.headers["location"] == target, alias

    for endpoint in ("/graphql", "/api/graphql"):
        response = client.get(endpoint)
        assert response.status_code == 200, endpoint
        assert "graphiql" in response.text.lower(), endpoint

    introspection = client.post(
        "/graphql",
        json={"query": "{ __schema { queryType { name } mutationType { name } } }"},
    )
    assert introspection.status_code == 200
    schema = introspection.json()["data"]["__schema"]
    assert schema["queryType"]["name"] == "Query"
    assert schema["mutationType"]["name"] == "Mutation"
