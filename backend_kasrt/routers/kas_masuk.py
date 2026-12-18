import os
import uuid
import shutil
from fastapi import APIRouter, Depends, HTTPException, status, UploadFile, File, Form, Query
from sqlalchemy.orm import Session, joinedload
from typing import List, Optional
from database import get_db
import models
import schemas

router = APIRouter(prefix="/api/kas-masuk", tags=["Kas Masuk"])

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UPLOAD_BUKTI_DIR = os.path.join(BASE_DIR, "uploads", "bukti_transfer")
os.makedirs(UPLOAD_BUKTI_DIR, exist_ok=True)


def map_kas_masuk_to_response(km: models.KasMasuk) -> schemas.KasMasukResponse:
    return schemas.KasMasukResponse(
        id_kas_masuk=km.id_kas_masuk,
        user_id=km.user_id,
        kategori_id=km.kategori_id,
        metode_id=km.metode_id,
        bulan_tahun=km.bulan_tahun,
        nominal=km.nominal,
        bukti_transfer_url=km.bukti_transfer_url,
        status=km.status,
        catatan=km.catatan,
        created_at=km.created_at,
        user_nama_kk=km.user.nama_kk if km.user else None,
        user_no_rumah=km.user.no_rumah if km.user else None,
        user_no_hp=km.user.no_hp if km.user else None,
        kategori_nama_iuran=km.kategori.nama_iuran if km.kategori else None,
        kategori_jenis=km.kategori.jenis if km.kategori else None,
        metode_nama_bank=km.metode.nama_bank_ewallet if km.metode else None,
        metode_nomor_rekening=km.metode.nomor_rekening if km.metode else None,
        metode_atas_nama=km.metode.atas_nama if km.metode else None,
    )


@router.get("", response_model=List[schemas.KasMasukResponse])
def get_all_kas_masuk(
    user_id: Optional[int] = Query(None, description="Filter berdasarkan user_id"),
    status: Optional[str] = Query(None, description="Filter status: pending, lunas, ditolak"),
    bulan_tahun: Optional[str] = Query(None, description="Filter bulan tahun pembayaran"),
    db: Session = Depends(get_db)
):
    query = db.query(models.KasMasuk).options(
        joinedload(models.KasMasuk.user),
        joinedload(models.KasMasuk.kategori),
        joinedload(models.KasMasuk.metode)
    )

    if user_id is not None:
        query = query.filter(models.KasMasuk.user_id == user_id)
    if status is not None:
        query = query.filter(models.KasMasuk.status == status)
    if bulan_tahun is not None:
        query = query.filter(models.KasMasuk.bulan_tahun == bulan_tahun)

    records = query.order_by(models.KasMasuk.id_kas_masuk.desc()).all()
    return [map_kas_masuk_to_response(km) for km in records]


@router.get("/user/{user_id}", response_model=List[schemas.KasMasukResponse])
def get_kas_masuk_by_user(user_id: int, db: Session = Depends(get_db)):
    records = db.query(models.KasMasuk).options(
        joinedload(models.KasMasuk.user),
        joinedload(models.KasMasuk.kategori),
        joinedload(models.KasMasuk.metode)
    ).filter(models.KasMasuk.user_id == user_id).order_by(models.KasMasuk.id_kas_masuk.desc()).all()
    return [map_kas_masuk_to_response(km) for km in records]


@router.get("/{kas_masuk_id}", response_model=schemas.KasMasukResponse)
def get_kas_masuk_detail(kas_masuk_id: int, db: Session = Depends(get_db)):
    km = db.query(models.KasMasuk).options(
        joinedload(models.KasMasuk.user),
        joinedload(models.KasMasuk.kategori),
        joinedload(models.KasMasuk.metode)
    ).filter(models.KasMasuk.id_kas_masuk == kas_masuk_id).first()

    if not km:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Data kas masuk tidak ditemukan")
    return map_kas_masuk_to_response(km)


@router.post("", response_model=schemas.KasMasukResponse, status_code=status.HTTP_201_CREATED)
def create_kas_masuk(
    user_id: int = Form(...),
    kategori_id: int = Form(...),
    metode_id: int = Form(...),
    bulan_tahun: str = Form(...),
    nominal: int = Form(...),
    catatan: Optional[str] = Form(None),
    bukti_transfer: UploadFile = File(...),
    db: Session = Depends(get_db)
):
    # Validasi relasi
    user = db.query(models.User).filter(models.User.id_user == user_id).first()
    if not user:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User tidak ditemukan")

    kategori = db.query(models.KategoriIuran).filter(models.KategoriIuran.id_kategori == kategori_id).first()
    if not kategori:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Kategori iuran tidak ditemukan")

    metode = db.query(models.MetodePembayaran).filter(models.MetodePembayaran.id_metode == metode_id).first()
    if not metode:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Metode pembayaran tidak ditemukan")

    # Simpan file bukti transfer
    ext = os.path.splitext(bukti_transfer.filename)[1] if bukti_transfer.filename else ".jpg"
    filename = f"transfer_{uuid.uuid4().hex[:10]}{ext}"
    filepath = os.path.join(UPLOAD_BUKTI_DIR, filename)
    with open(filepath, "wb") as buffer:
        shutil.copyfileobj(bukti_transfer.file, buffer)

    bukti_url = f"/uploads/bukti_transfer/{filename}"

    new_km = models.KasMasuk(
        user_id=user_id,
        kategori_id=kategori_id,
        metode_id=metode_id,
        bulan_tahun=bulan_tahun,
        nominal=nominal,
        bukti_transfer_url=bukti_url,
        status="pending",
        catatan=catatan
    )
    db.add(new_km)
    db.commit()
    db.refresh(new_km)

    # Muat relasi untuk response
    return map_kas_masuk_to_response(new_km)


@router.put("/{kas_masuk_id}/verifikasi", response_model=schemas.KasMasukResponse)
def verifikasi_kas_masuk(
    kas_masuk_id: int,
    payload: schemas.VerifikasiKasMasuk,
    db: Session = Depends(get_db)
):
    km = db.query(models.KasMasuk).options(
        joinedload(models.KasMasuk.user),
        joinedload(models.KasMasuk.kategori),
        joinedload(models.KasMasuk.metode)
    ).filter(models.KasMasuk.id_kas_masuk == kas_masuk_id).first()

    if not km:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Data kas masuk tidak ditemukan")

    km.status = payload.status
    if payload.catatan is not None:
        km.catatan = payload.catatan

    db.commit()
    db.refresh(km)
    return map_kas_masuk_to_response(km)


@router.delete("/{kas_masuk_id}", status_code=status.HTTP_200_OK)
def delete_kas_masuk(kas_masuk_id: int, db: Session = Depends(get_db)):
    km = db.query(models.KasMasuk).filter(models.KasMasuk.id_kas_masuk == kas_masuk_id).first()
    if not km:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Data kas masuk tidak ditemukan")

    if km.bukti_transfer_url:
        old_path = os.path.join(BASE_DIR, km.bukti_transfer_url.lstrip("/"))
        if os.path.exists(old_path):
            try:
                os.remove(old_path)
            except OSError:
                pass

    db.delete(km)
    db.commit()
    return {"message": f"Data kas masuk dengan ID {kas_masuk_id} berhasil dihapus"}

