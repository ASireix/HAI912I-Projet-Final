#!/usr/bin/env python3
"""Publie les tâches du backlog HAI912I via GitHub CLI."""
import argparse
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parent.parent
FIRST_WAVE = "P0 P1 P2 P3 PS P4 P5 A02 E01 L01".split()
PARENTS = {
    "P": "Premier parcours Flutter · lire et afficher les capteurs",
    "A": "Contrat, accès HTTP et simulateur",
    "D": "Configuration et continuité de service",
    "E": "Capteurs, historique et accessibilité",
    "L": "LED, seuil et état confirmé",
    "V": "Recette, version release et rendu",
}
BLOCKED_BY = {
    "P2": ("P0", "P1"),
    "P3": ("P0", "P1"),
    "PS": ("P1",),
    "P4": ("P2", "P3", "PS"),
    "P5": ("P4",),
    "A03": ("P2", "A02"),
    "A04": ("PS",),
    "A05": ("PS",),
    "A06": ("P2",),
    "D01": ("P0", "PS"),
    "D02": ("P1",),
    "D03": ("D02",),
    "D04": ("A06",),
    "D05": ("L02", "L03"),
    "E01": ("P0",),
    "E02": ("P3",),
    "E03": ("P3",),
    "E04": ("P3",),
    "E05": ("E04",),
    "E06": ("P1",),
    "E07": ("E06",),
    "E08": ("E01",),
    "L02": ("L01", "P2"),
    "L03": ("L01",),
    "L04": ("L01", "P1"),
    "L05": ("L04",),
    "L06": ("L03", "L05"),
    "L07": ("A05", "L02", "L03", "L05", "L06"),
    "V01": ("P5", "E03", "E04"),
    "V02": ("L07",),
    "V03": ("D03", "D04", "E05"),
    "V04": ("P4", "A03", "D01", "D03", "D04", "D05", "E02", "E03", "E05", "E07", "E08", "L07"),
    "V05": ("V01", "V02", "V03", "V04"),
    "V06": ("V05",),
    "V07": ("V05", "V06"),
}


def read_tasks():
    tasks = {}
    pattern = re.compile(r"^\| (P[0-5S]|[ADELV]\d{2}) · (.+?) \| ")
    for line in (ROOT / "docs/issues-demarrage.md").read_text().splitlines():
        match = pattern.match(line)
        if not match:
            continue
        key, title = match.groups()
        if key in tasks:
            raise ValueError(f"Tâche dupliquée dans le backlog : {key}")
        _, _, author, deliverable, needs, evidence, _ = map(str.strip, line.split("|"))
        body = (
            f"## Responsable proposé\n{author}\n\n"
            f"## Livrable\n{deliverable}\n\n"
            f"## Prérequis\n{needs}\n\n"
            f"## Preuve attendue\n{evidence}"
        )
        tasks[key] = (f"{key} · {title}", body)
    return tasks


def gh(arguments, data=None):
    result = subprocess.run(
        ["gh", *arguments], cwd=ROOT, text=True, capture_output=True,
        input=json.dumps(data, ensure_ascii=False) if data is not None else None,
    )
    if result.returncode:
        raise RuntimeError(result.stderr.strip() or f"GitHub CLI a échoué : {arguments[0]}")
    return json.loads(result.stdout) if result.stdout.strip() else None


def marker(key):
    return f"<!-- hai912i-issue:{key} -->"


def publish(repo, tasks, parents, selected):
    prefix = f"repos/{repo}/issues"
    pages = gh(["api", "--paginate", "--slurp", f"{prefix}?state=all&per_page=100"])
    issues = [issue for page in pages for issue in page if "pull_request" not in issue]
    definitions = parents | tasks
    existing = {}
    for key, (title, _) in definitions.items():
        matches = [issue for issue in issues if marker(key) in (issue["body"] or "")]
        if not matches:
            matches = [issue for issue in issues if issue["title"] == title]
        if len(matches) > 1:
            raise ValueError(f"Plusieurs issues correspondent à {key} dans {repo}.")
        if matches:
            existing[key] = matches[0]

    for key in selected:
        absent = [dep for dep in BLOCKED_BY.get(key, ()) if dep not in selected and dep not in existing]
        if absent:
            raise ValueError(f"{key} nécessite des tickets à publier avec --only : {', '.join(absent)}")

    for key in [*parents, *selected]:
        if key not in existing:
            title, body = definitions[key]
            existing[key] = gh([
                "api", "--method", "POST", prefix, "--input", "-",
            ], {"title": title, "body": f"{body}\n\n{marker(key)}"})
        print(f"{key}  {existing[key]['html_url']}", flush=True)

    for parent_key in parents:
        parent = existing[parent_key]
        endpoint = f"{prefix}/{parent['number']}/sub_issues?per_page=100"
        children = gh(["api", endpoint])
        child_ids = {child["id"] for child in children}
        for key in selected:
            if parent_key == f"parent-{key[0]}" and existing[key]["id"] not in child_ids:
                gh(["api", "--method", "POST", endpoint.split("?")[0], "--input", "-"],
                   {"sub_issue_id": existing[key]["id"]})

    for key in selected:
        if key not in BLOCKED_BY:
            continue
        endpoint = f"{prefix}/{existing[key]['number']}/dependencies/blocked_by"
        dependencies = gh(["api", f"{endpoint}?per_page=100"])
        dependency_ids = {item["id"] for item in dependencies}
        for dep in BLOCKED_BY[key]:
            if existing[dep]["id"] not in dependency_ids:
                gh(["api", "--method", "POST", endpoint, "--input", "-"],
                   {"issue_id": existing[dep]["id"]})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", help="Dépôt OWNER/REPO. Par défaut : dépôt GitHub du clone.")
    parser.add_argument("--apply", action="store_true", help="Publier sur GitHub.")
    scope = parser.add_mutually_exclusive_group()
    scope.add_argument("--only", nargs="+", metavar="ID", help="Publier les tâches indiquées.")
    scope.add_argument("--all", action="store_true", help="Publier tout le backlog.")
    args = parser.parse_args()
    tasks = read_tasks()
    selected = list(dict.fromkeys(args.only or (list(tasks) if args.all else FIRST_WAVE)))
    unknown = set(selected) - tasks.keys()
    if unknown:
        raise ValueError(f"Tâches inconnues : {', '.join(sorted(unknown))}")
    parents = {
        f"parent-{group}": (
            title, "Les sous-issues portent les livrables et les preuves de validation de ce lot.",
        )
        for group, title in PARENTS.items() if any(key.startswith(group) for key in selected)
    }

    if not args.apply:
        for key in [*parents, *selected]:
            title = (parents | tasks)[key][0]
            needs = ", ".join(BLOCKED_BY.get(key, ()))
            print(f"{title}  [bloqué par {needs}]" if needs else title)
        print(f"Aperçu : {len(parents)} parents et {len(selected)} sous-issues.")
        return

    if not shutil.which("gh"):
        raise RuntimeError("Installe GitHub CLI et connecte-toi avec gh auth login.")
    repo_args = [args.repo] if args.repo else []
    repo = gh(["repo", "view", *repo_args, "--json", "nameWithOwner"])["nameWithOwner"]
    print(f"Dépôt cible : {repo}", flush=True)
    publish(repo, tasks, parents, selected)


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, ValueError) as error:
        print(error, file=sys.stderr)
        sys.exit(1)
