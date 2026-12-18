import os
import uuid
import shutil
from fastapi import APIRouter, Depends, HTTPException, status, UploadFile, File, Form
from sqlalchemy.orm import Session
from typing import List, Optional
from database import get_db
import models
import schemas

router = APIRouter(prefix="/api/metode", tags=["Metode Pembayaran"])

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UPLOAD_QRIS_DIR = os.path.join(BASE_DIR, "uploads", "qris")
os.makedirs(UPLOAD_QRIS_DIR, exist_ok=True)


@router.get("", response_model=List[schemas.MetodeResponse])
def get_all_metode(db: Session = Depends(get_db)):
    return db.query(models.MetodePembayaran).all()


@router.get("/{metode_id}", response_model=schemas.MetodeResponse)
def get_metode_by_id(metode_id: int, db: Session = Depends(get_db)):
    metode = db.query(models.MetodePembayaran).filter(models.MetodePembayaran.id_metode == metode_id).first()
    if not metode:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Metode pembayaran tidak ditemukan")
    return metode


@router.post("", response_model=schemas.MetodeResponse, status_code=status.HTTP_201_CREATED)
def create_metode(
    nama_bank_ewallet: str = Form(...),
    nomor_rekening: str = Form(...),
    atas_nama: str = Form(...),
    qris_image: Optional[UploadFile] = File(None),
    db: Session = Depends(get_db)
):
    qris_image_url = None
    if qris_image and qris_image.filename:
        ext = os.path.splitext(qris_image.filename)[1]
        filename = f"qris_{uuid.uuid4().hex[:10]}{ext}"
        filepath = os.path.join(UPLOAD_QRIS_DIR, filename)
        with open(filepath, "wb") as buffer:
            shutil.copyfileobj(qris_image.file, buffer)
        qris_image_url = f"/uploads/qris/{filename}"

    new_metode = models.MetodePembayaran(
        nama_bank_ewallet=nama_bank_ewallet,
        nomor_rekening=nomor_rekening,
        atas_nama=atas_nama,
        qris_image_url=qris_image_url
    )
    db.add(new_metode)
    db.commit()
    db.refresh(new_metode)
    return new_metode


@router.put("/{metode_id}", response_model=schemas.MetodeResponse)
def update_metode(
    metode_id: int,
    nama_bank_ewallet: Optional[str] = Form(None),
    nomor_rekening: Optional[str] = Form(None),
    atas_nama: Optional[str] = Form(None),
    qris_image: Optional[UploadFile] = File(None),
    hapus_qris: Optional[bool] = Form(False),
    db: Session = Depends(get_db)
):
    metode = db.query(models.MetodePembayaran).filter(models.MetodePembayaran.id_metode == metode_id).first()
    if not metode:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Metode pembayaran tidak ditemukan")

    if nama_bank_ewallet is not None:
        metode.nama_bank_ewallet = nama_bank_ewallet
    if nomor_rekening is not None:
        metode.nomor_rekening = nomor_rekening
    if atas_nama is not None:
        metode.atas_nama = atas_nama

    if hapus_qris:
        if metode.qris_image_url:
            old_path = os.path.join(BASE_DIR, metode.qris_image_url.lstrip("/"))
            if os.path.exists(old_path):
                try:
                    os.remove(old_path)
                except OSError:
                    pass
        metode.qris_image_url = None
    elif qris_image and qris_image.filename:
        # Hapus file lama jika ada
        if metode.qris_image_url:
            old_path = os.path.join(BASE_DIR, metode.qris_image_url.lstrip("/"))
            if os.path.exists(old_path):
                try:
                    os.remove(old_path)
                except OSError:
                    pass
        ext = os.path.splitext(qris_image.filename)[1]
        filename = f"qris_{uuid.uuid4().hex[:10]}{ext}"
        filepath = os.path.join(UPLOAD_QRIS_DIR, filename)
        with open(filepath, "wb") as buffer:
            shutil.copyfileobj(qris_image.file, buffer)
        metode.qris_image_url = f"/uploads/qris/{filename}"

    db.commit()
    db.refresh(metode)
    return metode


@router.delete("/{metode_id}", status_code=status.HTTP_200_OK)
def delete_metode(metode_id: int, db: Session = Depends(get_db)):
    metode = db.query(models.MetodePembayaran).filter(models.MetodePembayaran.id_metode == metode_id).first()
    if not metode:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Metode pembayaran tidak ditemukan")

    if metode.qris_image_url:
        file_path = os.path.join(BASE_DIR, metode.qris_image_url.lstrip("/"))
        if os.path.exists(file_path):
            try:
                os.remove(file_path)
            except OSError:
                pass

    db.delete(metode)
    db.commit()
    return {"message": f"Metode pembayaran dengan ID {metode_id} berhasil dihapus"}

