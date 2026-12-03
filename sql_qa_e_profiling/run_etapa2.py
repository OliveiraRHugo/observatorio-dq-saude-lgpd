"""Executa a Etapa 2: cria o banco DuckDB (raw) e imprime o diagnostico de Data Profiling."""
from pathlib import Path
import duckdb

ROOT = Path(__file__).resolve().parent.parent
DB_PATH = ROOT / "data" / "saude.duckdb"
SEED_SQL = ROOT / "data" / "seed_sintetico.sql"
PROF_SQL = ROOT / "sql_qa_e_profiling" / "01_data_profiling_6_dimensoes.sql"


def main() -> None:
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    con = duckdb.connect(str(DB_PATH))
    print(f"[1/2] Carregando camada RAW em {DB_PATH} ...")
    con.execute(SEED_SQL.read_text(encoding="utf-8"))

    for tbl in ["raw.recepcao", "raw.prontuario", "raw.faturamento_sus"]:
        qtd = con.execute(f"SELECT COUNT(*) FROM {tbl}").fetchall()[0][0]
        print(f"      -> {tbl}: {qtd} linhas carregadas")

    print("\n[2/2] Executando Data Profiling (6 Dimensoes de Data Quality):\n")
    rel = con.sql(PROF_SQL.read_text(encoding="utf-8"))
    rel.show(max_width=160)
    con.close()


if __name__ == "__main__":
    main()
