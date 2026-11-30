// SessionStart hook (owner decision 2026-11-30): if .claude/owner-reminder.md holds text,
// show it to the owner and tell Claude to mention it once in its first reply.
// Clear the reminder by emptying or deleting that file.
const fs = require("fs");
const path = require("path");

const dir = process.env.CLAUDE_PROJECT_DIR || process.cwd();
const file = path.join(dir, ".claude", "owner-reminder.md");
let text = "";
try {
	text = fs.readFileSync(file, "utf8").trim();
} catch (e) {
	process.exit(0);
}
if (!text) process.exit(0);

const context =
	"OWNER REMINDER (from .claude/owner-reminder.md): " +
	text +
	"\nIf this session was started by the owner (not a hasseln task or art-lane session started by the dispatcher), " +
	"mention this reminder in German, briefly, at the start of your first reply and ask whether to do it now. " +
	"Do not act on it without the owner's answer. Dispatcher-started task sessions ignore it.";

process.stdout.write(
	JSON.stringify({
		systemMessage: "Erinnerung: " + text,
		hookSpecificOutput: { hookEventName: "SessionStart", additionalContext: context },
	})
);
