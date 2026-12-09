from __future__ import annotations

from fastapi import APIRouter, Body, Depends
from sqlalchemy.orm import Session

from ..database import get_db
from ..services.midtrans import MidtransService

router = APIRouter(tags=["payments"])


@router.post("/payments/midtrans/notification")
def midtrans_notification(payload: dict = Body(...), db: Session = Depends(get_db)):
    payment = MidtransService(db).handle_notification(payload)
    return {
        "message": "Notifikasi Midtrans diproses.",
        "status": payment.status,
    }
