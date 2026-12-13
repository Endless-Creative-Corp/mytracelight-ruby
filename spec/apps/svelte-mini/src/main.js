import * as MyTraceLight from "@mytracelight/svelte";
import { mount } from "svelte";
import App from "./App.svelte"

MyTraceLight.init({
  dsn: import.meta.env.MYTRACELIGHT_DSN || "https://user:secret@mytracelight.localdomain/42",
  debug: true,
  integrations: [MyTraceLight.browserTracingIntegration(), MyTraceLight.replayIntegration()],
  tracesSampleRate: 1.0,
  replaysSessionSampleRate: 1.0,
  replaysOnErrorSampleRate: 1.0,
  tracePropagationTargets: ["localhost:4000"],
});

const app = mount(App, {
  target: document.getElementById("app"),
})

export default app
