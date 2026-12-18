import os
import uuid
import shutil
from datetime import date, datetime
from fastapi import APIRouter, Depends, HTTPException, status, UploadFile, File, Form, Query
from sqlalchemy.orm import Session, joinedload
from typing import List, Optional
from database import get_db
import models
import schemas

router = APIRouter(prefix="/api/kas-keluar", tags=["Kas Keluar"])

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UPLOAD_NOTA_DIR = os.path.join(BASE_DIR, "uploads", "nota")
os.makedirs(UPLOAD_NOTA_DIR, exist_ok=True)


def map_kas_keluar_to_response(kk: models.KasKeluar) -> schemas.KasKeluarResponse:
    return schemas.KasKeluarResponse(
        id_kas_keluar=kk.id_kas_keluar,
        user_id=kk.user_id,
        keperluan=kk.keperluan,
        nominal=kk.nominal,
        tanggal=kk.tanggal,
        keterangan=kk.keterangan,
        bukti_nota_url=kk.bukti_nota_url,
        nama_bendahara=kk.user.nama_kk if kk.user else None
    )


@router.get("", response_model=List[schemas.KasKeluarResponse])
def get_all_kas_keluar(
    start_date: Optional[date] = Query(None, description="Filter tanggal mulai"),
    end_date: Optional[date] = Query(None, description="Filter tanggal akhir"),
    db: Session = Depends(get_db)
):
    query = db.query(models.KasKeluar).options(joinedload(models.KasKeluar.user))
    if start_date:
        query = query.filter(models.KasKeluar.tanggal >= start_date)
    if end_date:
        query = query.filter(models.KasKeluar.tanggal <= end_date)

    records = query.order_by(models.KasKeluar.tanggal.desc(), models.KasKeluar.id_kas_keluar.desc()).all()
    return [map_kas_keluar_to_response(kk) for kk in records]


@router.get("/{kas_keluar_id}", response_model=schemas.KasKeluarResponse)
def get_kas_keluar_detail(kas_keluar_id: int, db: Session = Depends(get_db)):
    kk = db.query(models.KasKeluar).options(joinedload(models.KasKeluar.user)).filter(models.KasKeluar.id_kas_keluar == kas_keluar_id).first()
    if not kk:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Data kas keluar tidak ditemukan")
    return map_kas_keluar_to_response(kk)


@router.post("", response_model=schemas.KasKeluarResponse, status_code=status.HTTP_201_CREATED)
def create_kas_keluar(
    keperluan: str = Form(...),
    nominal: int = Form(...),
    tanggal: str = Form(..., description="Format YYYY-MM-DD"),
    keterangan: Optional[str] = Form(None),
    user_id: Optional[int] = Form(None),
    bukti_nota: Optional[UploadFile] = File(None),
    db: Session = Depends(get_db)
):
    if user_id is not None:
        user = db.query(models.User).filter(models.User.id_user == user_id).first()
        if not user:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User bendahara tidak ditemukan")

    try:
        tanggal_obj = datetime.strptime(tanggal, "%Y-%m-%d").date()
    except ValueError:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Format tanggal salah, harus YYYY-MM-DD")

    bukti_nota_url = None
    if bukti_nota and bukti_nota.filename:
        ext = os.path.splitext(bukti_nota.filename)[1]
        filename = f"nota_{uuid.uuid4().hex[:10]}{ext}"
        filepath = os.path.join(UPLOAD_NOTA_DIR, filename)
        with open(filepath, "wb") as buffer:
            shutil.copyfileobj(bukti_nota.file, buffer)
        bukti_nota_url = f"/uploads/nota/{filename}"

    new_kk = models.KasKeluar(
        user_id=user_id,
        keperluan=keperluan,
        nominal=nominal,
        tanggal=tanggal_obj,
        keterangan=keterangan,
        bukti_nota_url=bukti_nota_url
    )
    db.add(new_kk)
    db.commit()
    db.refresh(new_kk)

    # Muat relasi user
    if new_kk.user_id:
        db.refresh(new_kk, attribute_names=["user"])

    return map_kas_keluar_to_response(new_kk)


@router.put("/{kas_keluar_id}", response_model=schemas.KasKeluarResponse)
def update_kas_keluar(
    kas_keluar_id: int,
    keperluan: Optional[str] = Form(None),
    nominal: Optional[int] = Form(None),
    tanggal: Optional[str] = Form(None),
    keterangan: Optional[str] = Form(None),
    user_id: Optional[int] = Form(None),
    bukti_nota: Optional[UploadFile] = File(None),
    hapus_nota: Optional[bool] = Form(False),
    db: Session = Depends(get_db)
):
    kk = db.query(models.KasKeluar).options(joinedload(models.KasKeluar.user)).filter(models.KasKeluar.id_kas_keluar == kas_keluar_id).first()
    if not kk:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Data kas keluar tidak ditemukan")

    if keperluan is not None:
        kk.keperluan = keperluan
    if nominal is not None:
        kk.nominal = nominal
    if tanggal is not None:
        try:
            kk.tanggal = datetime.strptime(tanggal, "%Y-%m-%d").date()
        except ValueError:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Format tanggal salah, harus YYYY-MM-DD")
    if keterangan is not None:
        kk.keterangan = keterangan
    if user_id is not None:
        user = db.query(models.User).filter(models.User.id_user == user_id).first()
        if not user:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User tidak ditemukan")
        kk.user_id = user_id

    if hapus_nota:
        if kk.bukti_nota_url:
            old_path = os.path.join(BASE_DIR, kk.bukti_nota_url.lstrip("/"))
            if os.path.exists(old_path):
                try:
                    os.remove(old_path)
                except OSError:
                    pass
        kk.bukti_nota_url = None
    elif bukti_nota and bukti_nota.filename:
        if kk.bukti_nota_url:
            old_path = os.path.join(BASE_DIR, kk.bukti_nota_url.lstrip("/"))
            if os.path.exists(old_path):
                try:
                    os.remove(old_path)
                except OSError:
                    pass
        ext = os.path.splitext(bukti_nota.filename)[1]
        filename = f"nota_{uuid.uuid4().hex[:10]}{ext}"
        filepath = os.path.join(UPLOAD_NOTA_DIR, filename)
        with open(filepath, "wb") as buffer:
            shutil.copyfileobj(bukti_nota.file, buffer)
        kk.bukti_nota_url = f"/uploads/nota/{filename}"

    db.commit()
    db.refresh(kk)
    return map_kas_keluar_to_response(kk)


@router.delete("/{kas_keluar_id}", status_code=status.HTTP_200_OK)
def delete_kas_keluar(kas_keluar_id: int, db: Session = Depends(get_db)):
    kk = db.query(models.KasKeluar).filter(models.KasKeluar.id_kas_keluar == kas_keluar_id).first()
    if not kk:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Data kas keluar tidak ditemukan")

    if kk.bukti_nota_url:
        old_path = os.path.join(BASE_DIR, kk.bukti_nota_url.lstrip("/"))
        if os.path.exists(old_path):
            try:
                os.remove(old_path)
            except OSError:
                pass

    db.delete(kk)
    db.commit()
    return {"message": f"Data kas keluar dengan ID {kas_keluar_id} berhasil dihapus"}

