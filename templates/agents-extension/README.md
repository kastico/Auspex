# __NAME__

Agent source extension scaffolded from `templates/agents-extension`.

Copy the folder to `~/.config/auspex/extensions/__ID__/` and restart the shell
(or add an extension entry in Settings → Dynamic Island → Content).

`Agents.qml` exposes `agents` to the AI Agents page. Each agent is a plain object:

```js
{
  key: "my-agent-1",          // stable across refreshes
  id: "my-provider",
  name: "My Provider",
  status: "working",          // working | running | attention | idle | done
  project: "Auspex",
  prompt: "Fix the test",
  action: "Run pytest",
  model: "local-model",
  color: "#4c8dff",           // optional; auto-assigned when omitted
  activity: ["Run pytest"],   // optional, newest first
  summary: "Last output…",    // optional
  files: ["src/app.py"],      // optional touched files
  started: 1790000000
}
```

Optional `reply(key, text)` and `interrupt(key)` functions route actions from the
Island to your provider. Assign a new array to `agents` whenever it changes.
The source loads only while the `notchAgents` Feature is installed.
