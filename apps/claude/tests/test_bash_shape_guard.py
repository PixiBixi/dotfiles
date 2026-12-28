import json
import subprocess
import unittest
from pathlib import Path

HOOK = Path(__file__).resolve().parent.parent / "hooks" / "bash-shape-guard.sh"


def denied(command):
    payload = json.dumps({"tool_input": {"command": command}})
    out = subprocess.run(["bash", str(HOOK)], input=payload, capture_output=True, text=True, check=True).stdout
    return "deny" in out


class CatTest(unittest.TestCase):
    def test_plain_file_read_is_denied(self):
        for c in ("cat /tmp/a.yml", "cd /tmp && cat a.yml", "cat a b; ls", "ls\ncat a.yml"):
            self.assertTrue(denied(c), c)

    def test_other_uses_pass(self):
        for c in ("cat > f <<'EOF'\ncat x\nEOF", "cat a | head -5", "cat a b > c", "cat a >> c",
                  "x=$(cat f)", "kubectl exec p -- cat /etc/hosts", 'echo "cat file"', "cat <<EOF\nx\nEOF",
                  "git commit -m 'x\ncat y'",
                  "{ cat a; cat b; } > out", "(cd d; cat a) | wc -l", "for f in a b; do cat x; done > o",
                  "kubectl exec p -- \\\n  cat /etc/hosts", "echo a |\ncat f", "cat <<\\EOF\ncat a\nEOF"):
            self.assertFalse(denied(c), c)


if __name__ == "__main__":
    unittest.main()
