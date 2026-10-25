"""Ejecuta scripts/generate_data.sql contra la base de datos del proyecto."""
import pathlib
import duckdb

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sql = (RAIZ / "scripts" / "generate_data.sql").read_text(encoding="utf-8")

con = duckdb.connect(str(RAIZ / "voiceagents.duckdb"))
con.execute(sql)

for tabla in ("gestorias", "pricing", "calls"):
    n = con.execute(f"select count(*) from raw.{tabla}").fetchone()[0]
    print(f"  raw.{tabla:<10} {n:>8,} filas")
con.close()