// Checks the direction of the dependencies between the packages.
import { readdirSync, readFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const src = resolve(dirname(fileURLToPath(import.meta.url)), "../../src");
// Package -> objects of the AI Bridge it may use besides its own
const allowed = {
  // Nothing in the apps knows MCP. The app for tools also works without the agent.
  zaib_base_admin: /^(?!z.._aib_(mcp|agent|llm|http))/,
  // Uses nothing of ai-bridge-onprem, so it stays in ABAP Cloud
  zaib_agent_admin: /^z(if_aib_(catalog|agent_store|llm_factory|llm_transport|transport)|cl_aib_(agent_store|transport)|cx_aib_(llm|message|tool))$/,
  // For every entry point and every tool on RAP objects, so it knows none of them
  zaib_rap_tools: /^(?!z.._aib_(mcp|admin|bp_|transport|agent|llm|http))/,
  // Needs only the tool base
  zaib_query_tools: /^(?!z.._aib_(mcp|admin|bp_|transport|agent|llm|http|rap_|service_))/,
  // The entry point needs neither the apps nor the agent
  zaib_mcp_http: /^(?!z.._aib_(admin|bp_|transport|agent|llm))/,
};
let errors = 0;
for (const [name, pattern] of Object.entries(allowed)) {
  const files = readdirSync(join(src, name)).filter((file) => file.endsWith(".abap"));
  const own = new Set(files.map((file) => file.split(".")[0]));
  for (const file of files) {
    readFileSync(join(src, name, file), "utf8").split("\n").forEach((line, index) => {
      if (/^\s*["*]/.test(line)) return;
      for (const [object] of line.toLowerCase().matchAll(/\bz(?:cl|if|cx)_aib_\w+/g)) {
        if (own.has(object) || pattern.test(object)) continue;
        console.error(`${name}/${file}:${index + 1} must not use ${object}`);
        errors++;
      }
    });
  }
}
console.log(`layers: ${errors} issue(s) found`);
process.exit(errors ? 1 : 0);
