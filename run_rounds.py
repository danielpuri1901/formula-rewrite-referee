"""Model calls and the round trip to GitHub Actions. Standard library only; the referee is Julia.

python3 run_rounds.py try1 | loop2 | blind2 | loop3 | blind3   ask the model, write answers/<round>.txt
python3 run_rounds.py fetch                                    wait for Actions, take results/ from the run
"""
import json, pathlib, re, shutil, subprocess, sys, tempfile, time, tomllib

ROOT = pathlib.Path(__file__).resolve().parent
LOG = ROOT / "calls.jsonl"
LIMIT, BATCH = 60, 3
SYSTEM = "You rewrite floating-point formulas. Reply only with the requested lines."
TASK = """Rewrite each formula in Julia so that it is more accurate in Float64 arithmetic.
It must keep the same mathematical value on every input that satisfies its precondition, and the domain must not shrink.
Allowed: numbers, the formula's own variables, pi, + - * / ^, sqrt cbrt exp expm1 exp2 log log1p log2 log10
sin cos tan asin acos atan sinh cosh tanh asinh acosh atanh hypot fma abs min max copysign,
comparisons, && || !, and `condition ? a : b`. Nothing else.
Answer with exactly one line per formula, in this format and with no other text:
F00: <expression>
"""


def call(prompt, record):
    lines = LOG.read_text().splitlines() if LOG.exists() else []
    started = sum('"event": "start"' in line for line in lines)
    if started >= LIMIT:
        sys.exit(f"refused: {LIMIT} calls used")
    def log(event, **data):
        with LOG.open("a") as f:
            f.write(json.dumps({"event": event, "call": started + 1, **record, **data}) + "\n")
    log("start", system=SYSTEM, prompt=prompt)
    with tempfile.TemporaryDirectory() as empty:
        out = subprocess.run(
            ["claude", "-p", "--model", "haiku", "--safe-mode", "--tools", "", "--strict-mcp-config",
             "--no-session-persistence", "--system-prompt", SYSTEM, "--output-format", "json"],
            input=prompt, cwd=empty, capture_output=True, text=True, timeout=600)
    try:
        reply = json.loads(out.stdout)
        answer = reply["result"]
    except (ValueError, KeyError):
        log("failed", returncode=out.returncode)
        return ""
    # A model answer can repeat the working folder; cut any local path before it is saved.
    answer = re.sub(r"\S*/(Users|private|var/folders)/\S*", "[local path removed]", answer)
    log("answer", answer=answer, usage=reply.get("usage"), modelUsage=reply.get("modelUsage"))
    return answer


def block(f, history):
    text = f"\n{f['id']}\nvariables: {', '.join(f['vars'])}\nprecondition: {f['pre'] or 'none'}\nformula: {f['body']}\n"
    for answer, message in history:
        text += f"your earlier answer: {answer}\nfeedback on it:\n{message}\n"
    return text


def read_answers(name):
    path = ROOT / "answers" / f"{name}.txt"
    return dict(line.split(": ", 1) for line in path.read_text().splitlines()) if path.exists() else {}


def round_(name):
    if (ROOT / "answers" / f"{name}.txt").exists():
        sys.exit(f"{name} already has answers")
    formulas = tomllib.loads((ROOT / "formulas.toml").read_text())["formula"]
    arm, number = name[:-1], int(name[-1])
    earlier = ["try1"] + [f"{arm}{n}" for n in range(2, number)] if number > 1 else []
    feedback = tomllib.loads((ROOT / "results" / "feedback.toml").read_text()) if earlier else {}
    for tag in earlier:  # every earlier round must be judged before the next one
        for i in read_answers(tag):
            assert tag in feedback[i], f"no verdict for {tag} {i}: run fetch first"
    todo = [f for f in formulas if not any(feedback[f["id"]].get(t, {}).get("ok") for t in earlier)]
    answers = {}

    def ask(batch):
        prompt = TASK
        for f in batch:
            history = []
            if arm == "loop":
                history = [(read_answers(t).get(f["id"], "(no answer)"),
                            feedback[f["id"]].get(t, {}).get("message", "No answer line was found.")) for t in earlier]
            prompt += block(f, history)
        reply = call(prompt, {"round": name, "ids": [f["id"] for f in batch]})
        for f in batch:
            found = re.search(rf"^\W*{f['id']}\W*:\s*(.+?)`?\s*$", reply, re.M)
            if found:
                answers[f["id"]] = found[1].strip().strip("`")

    for start in range(0, len(todo), BATCH):
        batch = todo[start:start + BATCH]
        ask(batch)
        missing = [f for f in batch if f["id"] not in answers]
        if missing:
            ask(missing)  # one repeat for missing lines, in every arm alike
    (ROOT / "answers").mkdir(exist_ok=True)
    (ROOT / "answers" / f"{name}.txt").write_text("".join(f"{i}: {a}\n" for i, a in sorted(answers.items())))
    print(f"{name}: {len(answers)} answers for {len(todo)} formulas")


def sh(*args):
    return subprocess.run(args, cwd=ROOT, check=True, capture_output=True, text=True).stdout.strip()


def fetch():
    sha = sh("git", "rev-parse", "HEAD")
    for _ in range(30):
        runs = json.loads(sh("gh", "run", "list", "--commit", sha, "--workflow", "referee", "--json", "databaseId"))
        if runs:
            break
        time.sleep(5)
    else:
        sys.exit("no run for this commit: push first")
    run = str(runs[0]["databaseId"])
    subprocess.run(["gh", "run", "watch", run, "--exit-status"], cwd=ROOT, check=True)
    with tempfile.TemporaryDirectory() as tmp:
        sh("gh", "run", "download", run, "-n", "referee", "-D", tmp)
        shutil.copytree(pathlib.Path(tmp) / "results", ROOT / "results", dirs_exist_ok=True)


if __name__ == "__main__":
    fetch() if sys.argv[1] == "fetch" else round_(sys.argv[1])
