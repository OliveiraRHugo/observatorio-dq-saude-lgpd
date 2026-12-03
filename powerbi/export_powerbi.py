"""Etapa 5: Exporta as tabelas certificadas (Gold, Quarentena, Scorecard, SCD2 e Elementary) para CSV no Power BI."""
from pathlib import Path
import csv
import duckdb

ROOT = Path(__file__).resolve().parent.parent
DB_PATH = ROOT / "data" / "saude.duckdb"
OUT_DIR = ROOT / "powerbi" / "dados_exportados"


def resolve_table(con: duckdb.DuckDBPyConnection, candidates: list[str]) -> str | None:
    """Retorna o primeiro schema.tabela existente no DuckDB."""
    for full_name in candidates:
        schema, table = full_name.split(".")
        exists = con.execute(
            """
            SELECT 1
            FROM information_schema.tables
            WHERE lower(table_schema) = lower(?)
              AND lower(table_name) = lower(?)
            LIMIT 1
            """,
            [schema, table],
        ).fetchall()
        if exists:
            return full_name
    return None


def export_query_to_csv(con: duckdb.DuckDBPyConnection, query: str, dest: Path) -> int:
    """Executa a query e salva em CSV UTF-8 com BOM (compativel com Power BI e Excel PT-BR)."""
    cur = con.execute(query)
    cols = [desc[0] for desc in cur.description]
    rows = cur.fetchall()
    with dest.open("w", newline="", encoding="utf-8-sig") as f:
        writer = csv.writer(f, delimiter=";")
        writer.writerow(cols)
        writer.writerows(rows)
    return len(rows)


def main() -> None:
    if not DB_PATH.exists():
        raise FileNotFoundError(f"Banco DuckDB nao encontrado em {DB_PATH}. Rode a Etapa 2 e o dbt build primeiro.")

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    con = duckdb.connect(str(DB_PATH), read_only=True)

    exports = [
        (
            "fct_atendimento_ouro.csv",
            ["gold.fct_atendimento_ouro", "prod_gold.fct_atendimento_ouro"],
            "SELECT * FROM {tbl}",
        ),
        (
            "qrt_atendimento_quarentena.csv",
            ["gold.qrt_atendimento_quarentena", "prod_gold.qrt_atendimento_quarentena"],
            "SELECT * FROM {tbl}",
        ),
        (
            "mart_dq_scorecard.csv",
            ["gold.mart_dq_scorecard", "prod_gold.mart_dq_scorecard"],
            "SELECT * FROM {tbl}",
        ),
        (
            "snp_recepcao_scd2.csv",
            ["snapshots.snp_recepcao", "prod_snapshots.snp_recepcao"],
            "SELECT * FROM {tbl}",
        ),
        (
            "obs_elementary_test_results.csv",
            ["elementary.elementary_test_results"],
            """
            SELECT
                test_name,
                table_name,
                column_name,
                test_type,
                status,
                severity,
                failures,
                detected_at,
                test_results_description
            FROM {tbl}
            ORDER BY detected_at DESC
            """,
        ),
    ]

    print(f"Exportando datasets do DuckDB ({DB_PATH}) para {OUT_DIR} ...")
    for filename, candidates, sql_template in exports:
        tbl = resolve_table(con, candidates)
        if not tbl:
            print(f"  [AVISO] Tabela nao encontrada ({', '.join(candidates)}) — pulando {filename}")
            continue
        qtd = export_query_to_csv(con, sql_template.format(tbl=tbl), OUT_DIR / filename)
        print(f"  [OK] {filename:<35} <- {tbl} ({qtd} linhas)")

    con.close()
    print("Exportacao concluida! Importe os arquivos de powerbi/dados_exportados/ no Power BI Desktop (separador ';').")


if __name__ == "__main__":
    main()
