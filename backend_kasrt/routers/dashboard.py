from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from sqlalchemy import func
from typing import Dict, List
from collections import defaultdict
from database import get_db
import models
import schemas

router = APIRouter(prefix="/api/dashboard", tags=["Dashboard"])


@router.get("", response_model=schemas.DashboardSummary)
def get_dashboard_summary(db: Session = Depends(get_db)):
    # 1. Total pemasukan (hanya status 'lunas')
    total_pemasukan = db.query(
        func.coalesce(func.sum(models.KasMasuk.nominal), 0)
    ).filter(models.KasMasuk.status == "lunas").scalar() or 0

    # 2. Total pengeluaran
    total_pengeluaran = db.query(
        func.coalesce(func.sum(models.KasKeluar.nominal), 0)
    ).scalar() or 0

    # 3. Saldo akhir
    saldo_akhir = total_pemasukan - total_pengeluaran

    # 4. Status hitungan user & transaksi
    total_warga = db.query(func.count(models.User.id_user)).filter(models.User.role == "warga").scalar() or 0
    transaksi_pending = db.query(func.count(models.KasMasuk.id_kas_masuk)).filter(models.KasMasuk.status == "pending").scalar() or 0
    transaksi_lunas = db.query(func.count(models.KasMasuk.id_kas_masuk)).filter(models.KasMasuk.status == "lunas").scalar() or 0
    transaksi_ditolak = db.query(func.count(models.KasMasuk.id_kas_masuk)).filter(models.KasMasuk.status == "ditolak").scalar() or 0

    # 5. Rekapitulasi bulanan untuk chart
    # Agregasi pemasukan bulanan (status 'lunas')
    monthly_in_query = db.query(
        func.date_format(models.KasMasuk.created_at, '%Y-%m').label("bulan"),
        func.sum(models.KasMasuk.nominal).label("total")
    ).filter(models.KasMasuk.status == "lunas").group_by("bulan").all()

    # Agregasi pengeluaran bulanan
    monthly_out_query = db.query(
        func.date_format(models.KasKeluar.tanggal, '%Y-%m').label("bulan"),
        func.sum(models.KasKeluar.nominal).label("total")
    ).group_by("bulan").all()

    monthly_map: Dict[str, Dict[str, int]] = defaultdict(lambda: {"pemasukan": 0, "pengeluaran": 0})

    for row in monthly_in_query:
        if row.bulan:
            monthly_map[row.bulan]["pemasukan"] = int(row.total or 0)

    for row in monthly_out_query:
        if row.bulan:
            monthly_map[row.bulan]["pengeluaran"] = int(row.total or 0)

    # Urutkan berdasarkan bulan secara ascending
    sorted_months = sorted(monthly_map.keys())
    rekapitulasi: List[schemas.RekapitulasiBulanan] = [
        schemas.RekapitulasiBulanan(
            bulan=bulan,
            pemasukan=monthly_map[bulan]["pemasukan"],
            pengeluaran=monthly_map[bulan]["pengeluaran"]
        )
        for bulan in sorted_months
    ]

    return schemas.DashboardSummary(
        total_pemasukan=int(total_pemasukan),
        total_pengeluaran=int(total_pengeluaran),
        saldo_akhir=int(saldo_akhir),
        total_warga=int(total_warga),
        transaksi_pending=int(transaksi_pending),
        transaksi_lunas=int(transaksi_lunas),
        transaksi_ditolak=int(transaksi_ditolak),
        rekapitulasi_bulanan=rekapitulasi
    )

