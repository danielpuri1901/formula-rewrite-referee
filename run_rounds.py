"""Model calls and the round trip to GitHub Actions. Standard library only; the referee is Julia.

python3 run_rounds.py ask try1 [--runs opus-1] [--calls 1]     ask for that round in every run, two runs at a time
python3 run_rounds.py ask loop2 blind2
python3 run_rounds.py fetch                                    wait for Actions, take the verdicts and results

Each run has its folder runs/<name> with calls.jsonl, answers/ and feedback.toml.
A round that stopped continues where it was: the answers come from calls.jsonl.
"""
import argparse, concurrent.futures, json, pathlib, re, shutil, subprocess, sys, tempfile, time, tomllib

ROOT = pathlib.Path(__file__).resolve().parent
MODELS = {"haiku": "haiku", "opus": "claude-opus-5-6"}
RUNS = [f"{model}-{n}" for model in MODELS for n in (1, 2, 3)]
LIMIT, REPEATS, BATCH = 60, 10, 3  # per run; a repeat asks again for a formula that this round already asked for
SYSTEM = "You rewrite floating-point formulas. Reply only with the requested lines."
TASK = """Rewrite each formula in Julia so that it is more accurate in Float64 arithmetic.
Inputs are any Float64 values that satisfy the precondition, from the smallest to the largest magnitude.
It must keep the same mathematical value on every input that satisfies its precondition, and the domain must not shrink.
Allowed: numbers, the formula's own variables, pi, + - * / ^, sqrt cbrt exp expm1 exp2 log log1p log2 log10
sin cos tan asin acos atan sinh cosh tanh asinh acosh atanh hypot fma abs min max copysign,
comparisons, && || !, and `condition ? a : b`. Nothing else.
Answer with exactly one line per formula, in this format and with no other text:
F00: <expression>
"""


def events(run):
    log = ROOT / "runs" / run / "calls.jsonl"
    return [json.loads(line) for line in log.read_text().splitlines()] if log.exists() else []


def starts(run):
    return [e for e in events(run) if e["event"] == "start"]


def call(run, prompt, record):
    started = len(starts(run))
    if started >= LIMIT:
        raise RuntimeError(f"{run}: {LIMIT} calls used")

    def log(event, **data):
        with (ROOT / "runs" / run / "calls.jsonl").open("a") as f:
            f.write(json.dumps({"event": event, "call": started + 1, **record, **data}) + "\n")

    log("start", system=SYSTEM, prompt=prompt)
    with tempfile.TemporaryDirectory() as empty:
        out = subprocess.run(
            ["claude", "-p", "--model", MODELS[run.split("-")[0]], "--safe-mode", "--tools", "", "--strict-mcp-config",
             "--no-session-persistence", "--system-prompt", SYSTEM, "--output-format", "json"],
            input=prompt, cwd=empty, capture_output=True, text=True, timeout=1800)
    try:
        reply = json.loads(out.stdout)
        answer = reply["result"]
        assert not reply.get("is_error")
    except (ValueError, KeyError, AssertionError):
        log("failed", returncode=out.returncode)
        raise RuntimeError(f"{run}: the call failed; run the same command again to continue")
    # A model answer can repeat the working folder; cut any local path before it is saved.
    answer = re.sub(r"\S*/(Users|private|var/folders)/\S*", "[local path removed]", answer)
    log("answer", answer=answer, usage=reply.get("usage"), modelUsage=reply.get("modelUsage"))


def block(f, history):
    text = f"\n{f['id']}\nvariables: {', '.join(f['vars'])}\nprecondition: {f['pre'] or 'none'}\nformula: {f['body']}\n"
    for answer, message in history:
        text += f"your earlier answer: {answer}\nfeedback on it:\n{message}\n"
    return text


def read_answers(run, name):
    path = ROOT / "runs" / run / "answers" / f"{name}.txt"
    return dict(line.split(": ", 1) for line in path.read_text().splitlines()) if path.exists() else {}


def collect(run, name):
    """Answer lines of one round, from the log. Writes runs/<run>/answers/<name>.txt."""
    answers = {}
    for e in events(run):
        if e["round"] == name and e["event"] == "answer":
            for i in e["ids"]:
                found = re.search(rf"^\W*{i}\W*:\s*(.+?)`?\s*$", e["answer"], re.M)
                if found:
                    answers[i] = found[1].strip().strip("`")
    (ROOT / "runs" / run / "answers").mkdir(parents=True, exist_ok=True)
    (ROOT / "runs" / run / "answers" / f"{name}.txt").write_text("".join(f"{i}: {a}\n" for i, a in sorted(answers.items())))
    return answers


def round_(run, name, max_calls):
    formulas = tomllib.loads((ROOT / "formulas.toml").read_text())["formula"]
    arm, number = name[:-1], int(name[-1])
    earlier = ["try1"] + [f"{arm}{n}" for n in range(2, number)] if number > 1 else []
    path = ROOT / "runs" / run / "feedback.toml"
    feedback = tomllib.loads(path.read_text()) if path.exists() else {}
    if any(name in row for row in feedback.values()):
        return print(f"{run} {name}: already judged, skipped")
    if earlier:
        asked = {i for e in starts(run) if e["round"] == "try1" for i in e["ids"]}
        assert len(asked) == len(formulas), "try1 is not finished"
    for tag in earlier:  # every earlier round must be judged before the next one
        for i in read_answers(run, tag):
            assert tag in feedback[i], f"no verdict for {tag} {i}: run fetch first"
    todo = [f for f in formulas if not any(feedback[f["id"]].get(t, {}).get("ok") for t in earlier)]
    made = 0
    for start in range(0, len(todo), BATCH):
        for _ in range(2):  # one repeat for missing lines, in every arm alike
            answers = collect(run, name)
            asks = [i for e in starts(run) if e["round"] == name for i in e["ids"]]
            batch = [f for f in todo[start:start + BATCH] if f["id"] not in answers and asks.count(f["id"]) < 2]
            if not batch or made >= max_calls:
                break
            repeat = any(f["id"] in asks for f in batch)
            if repeat and sum(e.get("repeat", False) for e in starts(run)) >= REPEATS:
                break
            prompt = TASK
            for f in batch:
                history = []
                if arm == "loop":
                    history = [(read_answers(run, t).get(f["id"], "(no answer)"),
                                feedback[f["id"]].get(t, {}).get("message", "No answer line was found.")) for t in earlier]
                prompt += block(f, history)
            call(run, prompt, {"round": name, "ids": [f["id"] for f in batch], "repeat": repeat})
            made += 1
    repeats = sum(e.get("repeat", False) for e in starts(run))
    print(f"{run} {name}: {len(collect(run, name))} answers for {len(todo)} formulas; calls {len(starts(run))}, repeats {repeats}")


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
    subprocess.run(["gh", "run", "watch", run, "--exit-status", "--interval", "30"], cwd=ROOT, check=True, capture_output=True)
    with tempfile.TemporaryDirectory() as tmp:
        sh("gh", "run", "download", run, "-D", tmp)
        for artifact in pathlib.Path(tmp).iterdir():  # each artifact keeps the repository layout
            shutil.copytree(artifact, ROOT, dirs_exist_ok=True)


def ask(rounds, runs, calls):
    def whole_run(run):
        (ROOT / "runs" / run).mkdir(parents=True, exist_ok=True)
        for name in rounds:
            round_(run, name, calls)

    with concurrent.futures.ThreadPoolExecutor(2) as pool:  # at most two claude calls at the same time
        jobs = [pool.submit(whole_run, run) for run in runs]
    errors = [str(j.exception()) for j in jobs if j.exception()]
    if errors:
        sys.exit("\n".join(errors))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("command", choices=["ask", "fetch"])
    parser.add_argument("rounds", nargs="*")
    parser.add_argument("--runs", default=",".join(RUNS))
    parser.add_argument("--calls", type=int, default=LIMIT)
    args = parser.parse_args()
    fetch() if args.command == "fetch" else ask(args.rounds, args.runs.split(","), args.calls)
