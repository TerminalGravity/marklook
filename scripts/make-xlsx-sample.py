"""Writes docs/samples/budget.xlsx, a synthetic two-sheet workbook. Run: uv run --with openpyxl scripts/make-xlsx-sample.py"""
from datetime import date, datetime
from pathlib import Path

from openpyxl import Workbook
from openpyxl.styles import Font

wb = Workbook()
ws = wb.active
ws.title = "Q4 budget"
ws.append(["Team", "Owner", "Budget", "Spent", "Used", "Review date", "Last update", "Approved"])
rows = [
    ("Platform", "Ada Lovelace", 120000, 84250.5, date(2026, 12, 4), datetime(2026, 11, 30, 9, 15), True),
    ("Design", "Grace Hopper", 45000, 47120, date(2026, 12, 2), datetime(2026, 11, 29, 16, 40), False),
    ("Data", "Alan Turing", 80000, 31800.75, date(2026, 12, 11), datetime(2026, 11, 28, 11, 5), True),
    ("Support", "Katherine Johnson", 30000, 12960, date(2026, 12, 9), datetime(2026, 11, 27, 14, 30), True),
    ("Security", "Radia Perlman", 65000, 66010.2, date(2026, 12, 1), datetime(2026, 11, 30, 8, 0), False),
]
for i, (team, owner, budget, spent, review, updated, ok) in enumerate(rows, start=2):
    ws.append([team, owner, budget, spent, None, review, updated, ok])
    ws.cell(row=i, column=5, value=spent / budget).number_format = "0.0%"
    ws.cell(row=i, column=3).number_format = "#,##0"
    ws.cell(row=i, column=4).number_format = "#,##0.00"
    ws.cell(row=i, column=6).number_format = "yyyy-mm-dd"
    ws.cell(row=i, column=7).number_format = "yyyy-mm-dd hh:mm"
for cell in ws[1]:
    cell.font = Font(bold=True)

vendors = wb.create_sheet("Vendors")
vendors.append(["Vendor", "Service", "Renewal", "Notes"])
vendors.append(["Northwind", "Hosting", date(2027, 3, 1), "Three-year term, renews with a 5% cap"])
vendors.append(["Contoso", "Email delivery", date(2027, 1, 15), "Move to annual billing"])
vendors.append(["Fabrikam", "Monitoring", date(2026, 12, 31), "Review seats before renewal"])
for r in range(2, 5):
    vendors.cell(row=r, column=3).number_format = "yyyy-mm-dd"

out = Path(__file__).resolve().parent.parent / "docs" / "samples" / "budget.xlsx"
wb.save(out)
print(out)
