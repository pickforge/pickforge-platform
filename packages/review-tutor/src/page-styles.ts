import { didot, geist, geistMono } from "./page-assets.ts";

export const pageStyles = `:root {
color-scheme:dark;--surface:#222225;--surface-1:#352c29;--surface-2:#353538;--field:#47423f;--marble:#e9e6df;--on-marble:#0a0a0b;--ease-forge:cubic-bezier(.28,.76,.24,1);--dur-press:190ms;--dur-state:360ms;--dur-panel:560ms;--motion:var(--dur-panel) var(--ease-forge);--text:#f2f2f3;--subtle:#d6d3d0;--muted:#bdb6b1;--hairline:rgba(255,255,255,.1);--hairline-strong:rgba(255,255,255,.14);--ember:#ff7a1a;--ember-soft:#ff9a4a;--green:#a4d8bc;--rose:#dda49e;--amber:#d9a441;--font-sans:Geist,Inter,ui-sans-serif,system-ui,sans-serif;--font-mono:Geist Mono,ui-monospace,SFMono-Regular,Menlo,monospace;--radius-card:22px;--radius-control:14px;--control-h:36px;--control-h-touch:44px;--topbar-h:60px;--toolbar-h:46px;--filehead-h:40px;--filehead-top:0px;--field-gap:14px;--rail-pad:20px;font:14px/1.5 var(--font-sans)}
@font-face {font-family:Geist;src:url("${geist}") format("woff2");font-weight:100 900}
@font-face {font-family:Geist Mono;src:url("${geistMono}") format("woff2");font-weight:100 900}
@font-face {font-family:GFS Didot;src:url("${didot}") format("woff2")}
* {
box-sizing:border-box}
[hidden] {
display:none!important}
html,body {
height:100%;margin:0;background:var(--surface);color:var(--text)}
body {
overflow:hidden}
@keyframes enter {
from {opacity:.45;transform:translateY(8px)}
}
button,input,select,textarea {
font:inherit;color:inherit}
button,select,input,textarea {
border:1px solid transparent;background:var(--surface-2);border-radius:var(--radius-control)}
select,input,textarea {
background:var(--field)}
button {
border-radius:999px;min-height:var(--control-h);padding:0 14px;cursor:pointer;font-size:13px;font-weight:500;white-space:nowrap;transition:transform var(--dur-press) var(--ease-forge),background-color var(--dur-state) var(--ease-forge),color var(--dur-state) var(--ease-forge),border-color var(--dur-state) var(--ease-forge)}
button:active:not(:disabled) {
transform:scale(.94)}
button:hover:not(:disabled) {
border-color:rgba(255,255,255,.28)}
button:disabled {
cursor:not-allowed;opacity:.48}
button:focus-visible,input:focus-visible,select:focus-visible,textarea:focus-visible,summary:focus-visible,[tabindex]:focus-visible {
outline:2px solid currentColor;outline-offset:3px}
.primary:focus-visible,.mobile-ask:focus-visible {
outline-color:var(--marble)}
input,select {
border-radius:999px;width:100%;height:var(--control-h);padding:0 14px}
textarea {
width:100%;padding:9px 10px;resize:vertical}
.topbar {
height:var(--topbar-h);display:flex;align-items:center;gap:10px;background:var(--surface);position:sticky;top:0;z-index:20}
.topbar,.workbench {
max-width:1440px;margin:auto;padding:0 clamp(14px,3vw,40px)}
.mark {
flex:none;display:block}
.brand {
font-size:17px;letter-spacing:-.03em;font-weight:500;white-space:nowrap}
#update {
position:relative;color:var(--ember);font-size:12px}
#update summary {
cursor:pointer}
#update div {
position:absolute;left:0;top:100%;z-index:10;width:max-content;max-width:55vw;overflow-wrap:anywhere;padding:12px;background:var(--surface-2);border:1px solid var(--hairline-strong);border-radius:var(--radius-control);color:var(--text)}
.eyebrow {
font:500 11px var(--font-mono);color:var(--muted)}
.open-config {
margin-left:auto}
.connection {
display:flex;align-items:center;gap:7px;color:var(--subtle);font:12px var(--font-mono)}
.connection:before {
content:"";width:7px;height:7px;background:currentColor;border-radius:50%}
.connection[data-state="connected"] {
color:var(--muted)}
.connection[data-state="reconnecting"],.connection[data-state="failed"] {
color:var(--rose)}
.ghost {
background:transparent}
.workbench {
height:calc(100dvh - var(--topbar-h));padding-bottom:20px}
.diff-pane {
min-width:0;min-height:0;height:100%;display:grid;grid-template-rows:auto auto minmax(0,1fr);grid-template-columns:minmax(0,1fr);column-gap:18px}
.diff-pane:has(>.tutor.open) {
grid-template-columns:minmax(0,1fr) clamp(320px,30vw,400px)}
.review-head,.toolbar {
grid-column:1/-1}
.source-setup[hidden]~:is(.review-head,.toolbar,.diff-scroll) {
animation:enter var(--motion)}
.review-head {
display:flex;align-items:center;gap:12px;justify-content:space-between;padding:18px 0}
.review-head h1,.intro h1,.dialog-head h2,.rail-head h2 {
margin:0;font:400 clamp(30px,3.5vw,44px)/1.12 "GFS Didot",Georgia,serif;letter-spacing:-.012em;color:var(--marble)}
.review-head h1 {
overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.source-setup {
min-height:0;max-height:100%;overflow:auto;grid-area:1/1/-1/-1;display:grid;align-items:safe center}
.source-setup:not([hidden])~*,body:has(.source-setup:not([hidden])) .mobile-ask {
display:none!important}
.intro {
display:grid;grid-template-columns:minmax(0,360px) minmax(0,280px);justify-content:space-between;gap:24px;width:min(100%,800px);margin:auto;padding:24px 0 64px;animation:enter var(--motion)}
.intro h1 {
align-self:end;font-size:clamp(38px,5vw,54px);text-wrap:balance}
.intro picture {
grid-area:1/2/3/3;align-self:center}
.intro img {
display:block;width:100%;height:auto;image-rendering:pixelated}
.source-grid {
display:grid;gap:16px;align-content:start}
.source-grid button,.source-grid input,.source-grid select {
min-height:48px}
.field {
display:block;min-width:0}
.field>span,.group-label {
display:block;color:var(--muted);font:500 10px var(--font-mono);letter-spacing:.14em;text-transform:uppercase;margin:0 0 6px}
.source-field {
grid-column:1/-1}
.source-field textarea {
min-height:150px;font-family:var(--font-mono)}
.source-actions {
grid-column:1/-1;display:flex;flex-wrap:wrap;gap:8px}
.primary {
background:var(--marble);color:var(--on-marble);font-weight:500;padding:0 22px}
.primary:hover:not(:disabled) {
background:var(--text)}
.primary.busy-neutral {
border-color:var(--hairline-strong);background:var(--surface-2);color:var(--text)}
.toolbar {
min-height:var(--toolbar-h);height:auto;flex:none;display:flex;align-items:center;gap:8px;row-gap:4px;padding:0 0 14px;background:var(--surface);flex-wrap:wrap}
.toolbar select {
width:auto;flex:1 1 120px;min-width:120px;max-width:280px}
.view-switch {
display:flex;align-items:center;flex:none;gap:2px;background:var(--surface)}
.view-switch .view-tab {
padding:0 12px;background:transparent;color:var(--subtle)}
.view-switch .view-tab[aria-selected="true"] {
background:var(--surface-2);color:var(--text)}
.toolbar .ghost {
border-color:transparent}
.toolbar .totals {
margin-left:auto;font:12px var(--font-mono);font-variant-numeric:tabular-nums}
.add {
color:var(--green)}
.delete {
color:var(--rose)}
.select-toggle {
display:none}
.diff-scroll {
grid-area:3/1;overflow:auto;min-height:0;scroll-behavior:smooth;border-radius:var(--radius-card)}
.empty {
display:block;margin:0;padding:56px 24px;color:var(--muted)}
.diff-preamble {
margin:14px 14px 4px;padding:10px 12px;border:1px solid var(--hairline);border-radius:var(--radius-card);background:var(--surface-1);color:var(--muted);font:11px/1.6 var(--font-mono);white-space:pre-wrap;overflow-wrap:anywhere}
.file {
background:var(--surface-1);border-radius:var(--radius-card);padding:8px 0 14px;margin-bottom:14px;scroll-margin-top:var(--filehead-top)}
.file-head {
position:sticky;top:0;z-index:3;background:var(--surface-1);border-radius:var(--radius-card) var(--radius-card) 0 0;display:flex;align-items:center;gap:10px;padding:0 14px;height:var(--filehead-h)}
.file-head button {
border:0;background:transparent;padding:0;width:28px;min-height:0;color:var(--muted);font-size:13px}
.file-head button:hover:not(:disabled) {
color:var(--text);border-color:transparent}
.file-path {
font:12px var(--font-mono);overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.file-counts {
margin-left:auto;flex:none;font:12px var(--font-mono);font-variant-numeric:tabular-nums}
.rows {
min-width:0}
.rows-chunk {
content-visibility:auto;contain-intrinsic-block-size:auto 3000px}
.diff-row {
display:grid;grid-template-columns:52px 52px 24px minmax(0,1fr);min-height:25px;align-items:stretch;font:13px/27px var(--font-mono);font-variant-ligatures:none;position:relative}
.diff-row.meta {
display:block;padding:3px 14px;min-height:0;color:var(--muted);background:transparent;font:10.5px/1.5 var(--font-mono);white-space:pre-wrap}
.diff-row.hunk {
display:block;padding:2px 14px;min-height:0;color:#aaaab2;background:rgba(255,255,255,.03);font-size:11px;line-height:1.6}
.diff-row.addition {
background:#14221e}
.diff-row.deletion {
background:#23191b}
.diff-row.selected {
box-shadow:inset 3px 0 var(--marble);background-image:linear-gradient(var(--hairline),var(--hairline))}
.diff-row.structure-landing {
box-shadow:inset 2px 0 var(--ember)}
.file.plain .diff-row {
grid-template-columns:52px 24px minmax(0,1fr)}
.file.plain .line-no:nth-child(2) {
display:none}
.line-no {
display:flex;align-items:flex-start;justify-content:flex-end;position:relative;color:#85858e;text-align:right;padding-right:12px;border-right:1px solid var(--hairline);user-select:none;cursor:pointer;font-variant-numeric:tabular-nums}
button.line-select {
display:flex;align-items:flex-start;justify-content:flex-end;min-height:25px;padding:0 12px 0 0;border:0;border-right:1px solid var(--hairline);border-radius:0;background:transparent;font:inherit;line-height:25px}
.diff-row[data-row]:hover:after {
content:"";position:absolute;inset:0;background:rgba(255,255,255,.035);pointer-events:none}
.line-action {
position:absolute;left:4px;top:4px;z-index:1;width:16px;height:16px;line-height:15px;text-align:center;border:1px solid var(--hairline-strong);border-radius:4px;background:var(--surface-2);color:var(--text);font:12px var(--font-mono);opacity:0;pointer-events:auto;cursor:pointer}
.diff-row[data-row]:hover .line-action,.line-select:focus-visible .line-action {
opacity:1}
.tutored-badge {
position:absolute;right:6px;top:3px;z-index:2;min-width:20px;min-height:20px;height:20px;padding:0 5px;border:1px solid var(--hairline-strong);border-radius:10px;background:var(--surface-2);color:var(--subtle);font:600 10px/18px var(--font-mono)}
.tutored-badge::before {
content:"";position:absolute;inset:-2px}
.tutored-badge:hover,.tutored-badge:focus-visible,.tutored-badge[aria-expanded=true] {
background:var(--ember);border-color:var(--ember);color:var(--on-marble)}
.diff-row.has-tutored .code {
padding-right:42px}
.marker {
text-align:center;color:var(--subtle);user-select:none;cursor:pointer}
.diff-row[data-row]:hover .line-no {
color:var(--text)}
.code {
white-space:pre-wrap;overflow-wrap:anywhere;padding:0 14px}
.rail {
display:none}
.rail.config-open {
display:block;position:fixed;inset:0 0 0 auto;width:min(100%,400px);z-index:50;overflow:auto;background:var(--surface-1);padding:20px;box-shadow:0 0 0 100vw #0a0a0ba3;animation:enter var(--motion)}
.rail-head,.dialog-head {
display:flex;align-items:center;justify-content:space-between;gap:8px;margin-bottom:14px}
.rail-head h2,.dialog-head h2 {
font-size:28px}
.tutor {
display:none;background:var(--surface-2);padding:18px;border-radius:var(--radius-card);min-width:0}
.tutor.open {
display:block;animation:enter var(--motion)}
.diff-pane>.tutor.open {
grid-area:3/2;min-height:0;max-height:100%;overflow:auto;align-self:start}
.tutor :is(select,textarea) {
background:var(--field)}
.config-section .field,.config-section .two {
margin-bottom:var(--field-gap)}
.config-actions {
margin-top:20px;padding-top:16px;border-top:1px solid var(--hairline)}
.selection-card {
margin-bottom:14px}
.selection-head {
display:flex;align-items:center;gap:10px}
.selection-head .selection-meta {
flex:1;min-width:0;overflow-wrap:anywhere}
.selection-head #clear-selection {
flex:none;min-height:28px;padding:0 10px;border-color:transparent;font-size:12px}
.selection-meta {
font:12px var(--font-mono)}
.selection-preview {
color:var(--subtle);font:12px/1.6 var(--font-mono);font-variant-ligatures:none;white-space:pre-wrap;margin:6px 0 0;overflow-wrap:anywhere}
.two {
display:grid;grid-template-columns:1fr 1fr;gap:10px}
.matches {
border:0;padding:0;margin:0 0 var(--field-gap)}
.matches legend {
padding:0}
.helper {
font-size:12px;color:var(--subtle);margin:4px 0 8px}
.three {
display:grid;grid-template-columns:repeat(3,1fr);gap:7px}
.question {
min-height:82px}
.tutor .field,.tutor .two {
margin-bottom:var(--field-gap)}
.ask-row {
display:flex;align-items:center;gap:8px}
.ask-row #cancel:disabled {
display:none}
.ask-row .primary {
flex:1}
.ask-helper {
color:var(--subtle);font-size:12px;margin:8px 0 0}
.ask-helper:empty {
display:none;margin:0}
.spinner {
display:inline-block;width:12px;height:12px;border:2px solid rgba(0,0,0,.3);border-top-color:#160a02;border-radius:50%;margin-right:7px;vertical-align:-2px;animation:spin .7s linear infinite}
.busy-dot {
display:inline-block;width:6px;height:6px;margin-right:8px;border-radius:50%;background:var(--ember);animation:blink 1.2s ease-in-out infinite}
.answer {
margin-top:12px;padding-top:10px;border-top:1px solid var(--hairline)}
.answer-head {
display:flex;flex-wrap:wrap;align-items:center;gap:8px;margin-bottom:8px}
.answer-label {
display:block;font:600 10px var(--font-mono);letter-spacing:.18em;text-transform:uppercase;color:var(--muted)}
.answer-attribution {
font:11px var(--font-mono);color:var(--subtle)}
.answer-attribution:empty {
display:none}
.history-pager {
display:flex;align-items:center;gap:5px;margin-left:auto;color:var(--muted);font:10px var(--font-mono)}
.history-pager button {
width:28px;min-height:28px;padding:0;border-color:transparent}
.answer-text {
font:14px/1.6 var(--font-sans);overflow-wrap:anywhere}
.answer-text>:first-child,.log-answer>:first-child {
margin-top:0}
.answer-text>:last-child,.log-answer>:last-child {
margin-bottom:0}
.answer-text p,.log-answer p {
margin:0 0 10px}
.answer-text h1,.answer-text h2,.answer-text h3,.answer-text h4,.answer-text h5,.answer-text h6,.log-answer h1,.log-answer h2,.log-answer h3,.log-answer h4,.log-answer h5,.log-answer h6 {
margin:16px 0 7px;color:var(--text);font-family:var(--font-sans);font-weight:650;line-height:1.3;letter-spacing:-.015em}
.answer-text h1,.log-answer h1 {
font-size:17px}
.answer-text h2,.log-answer h2 {
font-size:15px}
.answer-text h3,.log-answer h3 {
font-size:14px}
.answer-text h4,.answer-text h5,.answer-text h6,.log-answer h4,.log-answer h5,.log-answer h6 {
font-size:13px}
.answer-text code,.log-answer code {
padding:1px 4px;border:1px solid var(--hairline);border-radius:4px;background:var(--surface-2);font:12px/1.55 var(--font-mono);color:#e4e4e7}
.answer-text pre,.log-answer pre {
max-width:100%;margin:10px 0 12px;padding:10px 12px;overflow:auto;border:1px solid var(--hairline);border-radius:var(--radius-control);background:var(--surface);white-space:pre}
.answer-text pre code,.log-answer pre code {
padding:0;border:0;border-radius:0;background:transparent;font-size:11.5px;color:var(--text)}
.answer-text ul,.answer-text ol,.log-answer ul,.log-answer ol {
margin:7px 0 11px;padding-left:22px}
.answer-text li,.log-answer li {
margin:3px 0}
.answer-text blockquote,.log-answer blockquote {
margin:10px 0;padding:2px 0 2px 12px;border-left:2px solid var(--hairline-strong);color:var(--subtle)}
.answer-text hr,.log-answer hr {
height:1px;margin:14px 0;border:0;background:var(--hairline)}
.answer-text a,.log-answer a {
color:var(--ember-soft);text-decoration-color:rgba(255,154,74,.45);text-underline-offset:2px}
.answer-text a:hover,.log-answer a:hover {
text-decoration-color:currentColor}
.answer.streaming .answer-text:after {
content:"";display:inline-block;width:7px;height:1em;background:var(--ember);vertical-align:-2px;margin-left:2px;animation:blink .8s steps(1) infinite}
.error {
position:fixed;top:calc(var(--topbar-h) + 10px);left:50%;translate:-50% 0;z-index:60;max-width:min(560px,calc(100vw - 24px));padding:10px 14px;border:1px solid var(--ember);border-radius:var(--radius-control);background:var(--surface-2);color:var(--ember);white-space:pre-wrap;box-shadow:0 6px 24px rgba(0,0,0,.5)}
.error:empty {
display:none}
.structure-section {
contain:layout;min-width:0;padding:14px 14px 100px;overflow-x:hidden}
.structure-head {
display:flex;align-items:center;gap:12px;margin:0;flex-wrap:wrap}
.structure-head:has(> :not([hidden])) {
margin-bottom:10px}
.structure-mode-switch {
width:max-content;margin:0}
.structure-neighbours {
display:flex;align-items:center;gap:7px;color:var(--subtle);font-size:12px;cursor:pointer}
.structure-neighbours input {
width:auto;height:auto;margin:0;accent-color:var(--ember)}
#structure-graph {
max-width:100%;overflow-x:auto;overflow-y:hidden}
.structure-graph-svg {
display:block;max-width:none}
.structure-graph-node,.structure-graph-edge {
cursor:pointer}
.structure-graph-node rect {
fill:var(--surface-1);stroke:var(--hairline);stroke-width:1}
.structure-graph-node text {
fill:currentColor;font:12px var(--font-mono)}
.structure-graph-node.status-added,.structure-graph-edge.status-added,.structure-graph-marker.status-added {
color:var(--green)}
.structure-graph-node.status-removed,.structure-graph-edge.status-removed,.structure-graph-marker.status-removed {
color:var(--rose)}
.structure-graph-node.status-modified,.structure-graph-edge.status-modified,.structure-graph-marker.status-modified {
color:var(--amber)}
.structure-graph-node.status-unchanged,.structure-graph-node.status-renamed,.structure-graph-node.status-context,.structure-graph-edge.status-unchanged,.structure-graph-marker.status-unchanged {
color:var(--muted)}
.structure-graph-marker.status-selected {
color:var(--ember)}
.structure-graph-edge .structure-graph-line {
stroke:currentColor;stroke-width:1;vector-effect:non-scaling-stroke}
.structure-graph-edge.status-removed .structure-graph-line {
stroke-dasharray:4 3}
.structure-graph-edge.type-only {
opacity:.7}
.structure-graph-marker path {
fill:currentColor}
.structure-graph-node.graph-selected rect,.structure-graph-edge.graph-selected .structure-graph-line {
stroke:var(--ember);stroke-width:2}
.structure-graph-evidence {
margin-top:12px;border-top:1px solid var(--hairline)}
.structure-comparison {
margin:0 0 10px;color:var(--subtle);font:12px var(--font-mono)}
.structure-partial {
margin:0 0 14px;padding:10px 12px;border:1px solid var(--amber);border-radius:var(--radius-card);background:var(--surface-1);color:var(--subtle)}
.structure-partial p {
margin:0}
.structure-partial details {
margin-top:6px}
.structure-partial summary {
width:max-content;max-width:100%;color:var(--amber);cursor:pointer;font:600 11px var(--font-mono)}
.structure-partial ul {
margin:7px 0 0;padding-left:20px;overflow-wrap:anywhere}
.structure-error-card {
display:flex;align-items:center;gap:12px;padding:12px;border:1px solid var(--rose);border-radius:var(--radius-card);background:var(--surface-1)}
.structure-error-card p {
flex:1;min-width:0;margin:0;color:var(--rose);overflow-wrap:anywhere}
.structure-zero {
display:block;padding:24px 0;color:var(--muted)}
.structure-file {
min-width:0;border:1px solid var(--hairline);border-radius:var(--radius-card);overflow:clip;background:var(--surface-1)}
.structure-file + .structure-file {
margin-top:10px}
.structure-file-head {
position:static;min-width:0}
.structure-file-path {
min-width:0;margin:0;font:12px var(--font-mono);overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.status-chip,.connection-kind,.connection-type,.connection-context {
flex:none;color:var(--muted);font:600 10px var(--font-mono);letter-spacing:.1em;text-transform:uppercase}
.status-added {
color:var(--green)}
.status-removed {
color:var(--rose)}
.status-modified {
color:var(--amber)}
.status-context {
color:var(--muted)}
.structure-file-note {
display:block;padding:6px 14px;border-bottom:1px solid var(--hairline);color:var(--muted);font:11px var(--font-mono);overflow-wrap:anywhere}
.connection-list {
min-width:0}
.connection-row {
width:100%;min-width:0;min-height:32px;display:grid;grid-template-columns:auto minmax(0,1fr) auto auto;align-items:center;gap:9px;padding:3px 12px;border:0;border-radius:0;background:transparent;text-align:left;white-space:normal}
.connection-target-wrap {
min-width:0;display:flex;align-items:center;gap:7px;flex-wrap:wrap}
.connection-row:hover:not(:disabled) {
background:var(--surface-2)}
.connection-row.selected {
position:relative;z-index:1;outline:1px solid var(--ember);outline-offset:-1px;background:var(--surface-2)}
.connection-target {
min-width:0;color:var(--text);font:12px var(--font-mono);overflow-wrap:anywhere}
.connection-evidence {
margin:0;padding:0;list-style:none;border-top:1px solid var(--hairline);background:var(--surface)}
.connection-evidence li {
min-width:0;display:flex;align-items:center;gap:12px;padding:7px 12px 7px 22px;border-left:2px solid var(--hairline-strong)}
.connection-evidence li + li {
border-top:1px solid var(--hairline)}
.evidence-code {
flex:1;min-width:0;color:var(--subtle);font:12px/1.5 var(--font-mono);white-space:pre-wrap;overflow-wrap:anywhere}
.open-in-diff,.ask-tutor-evidence {
flex:none}
.log-section {
contain:layout;padding:20px 14px 100px;border-top:1px solid var(--hairline);scroll-margin-top:8px}
.log-head {
display:flex;align-items:center;gap:8px;flex-wrap:wrap}
.log-head h2 {
margin:0 auto 0 0;white-space:nowrap}
.log-entry {
border-left:1px solid var(--hairline-strong);padding:12px 0 14px 14px;margin-top:14px}
.log-entry + .log-entry {
border-top:1px solid var(--hairline-strong);margin-top:20px;padding-top:20px}
.log-entry h3 {
font-size:14px;font-weight:600;letter-spacing:-.01em;margin:0 0 6px}
.metadata {
font:11px var(--font-mono);color:var(--muted)}
.log-answer {
line-height:1.6;margin:10px 0;color:#d2d2d6;overflow-wrap:anywhere}
.log-entry textarea {
min-height:66px}
.entry-actions {
display:flex;align-items:center;gap:6px;margin-top:7px;flex-wrap:wrap}
.quiz-outcome[aria-pressed="true"] {
color:#7ee2ad;border-color:var(--green);background:rgba(85,201,147,.1)}
.review[aria-pressed="true"] {
color:#f2c766;border-color:var(--amber)}
.saved {
font-size:11px;color:var(--subtle)}
.mobile-ask {
display:none}
.sr-only {
position:absolute;width:1px;height:1px;padding:0;margin:-1px;overflow:hidden;clip:rect(0,0,0,0);white-space:nowrap;border:0}
@keyframes spin {
to {
transform:rotate(360deg)}
}
@keyframes blink {
50% {
opacity:0}
}

@media(min-width:630px) and (max-width:900px) {
.diff-pane:has(>.tutor.open) {
grid-template-columns:minmax(0,1fr) max(262px,34vw);column-gap:12px}
.tutor {
padding:14px}
.dialog-head h2 {
font-size:23px}
}
@media(min-width:630px) and (max-width:959px) {
.rows>.tutor.open {
margin:10px 14px;scroll-margin-top:calc(var(--filehead-h) + 8px)}
}
@media(max-width:900px) {
.line-action {
display:none}
.diff-row {
grid-template-columns:38px 38px 15px minmax(0,1fr)}
.line-no,button.line-select {
padding-right:6px}
.code {
padding:0 8px}
.file.plain .diff-row {
grid-template-columns:38px 15px minmax(0,1fr)}
}
@media(max-width:629px) {
:root {
--filehead-top:var(--topbar-h)}
body {
height:auto;min-height:100%;overflow:auto}
body.modal-open {
overflow:hidden}
.topbar {
padding:0 12px;gap:8px}
.workbench {
height:auto;padding:0 10px}
body:has(.source-setup[hidden]):not(:has(.tutor.open)) .workbench {
padding-bottom:84px}
.diff-pane {
display:block}
.source-setup {
min-height:calc(100dvh - var(--topbar-h));padding:0 10px}
.intro {
gap:18px}
.intro h1 {
font-size:32px}
.review-head h1 {
font-size:28px;white-space:normal;overflow-wrap:anywhere;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical}
.review-head {
padding:12px 4px}
.two,.three {
grid-template-columns:1fr}
.toolbar {
height:auto;padding:3px 8px 10px;gap:4px;flex-wrap:wrap}
.toolbar button,.toolbar select {
min-height:var(--control-h-touch);height:auto}
.toolbar select {
min-width:0;max-width:none;flex:1}
.toolbar button {
width:44px;padding:0;flex:none}
.view-switch {
flex:1 1 100%;width:100%}
.view-switch .view-tab {
width:auto;flex:1;min-height:var(--control-h-touch)}
.toolbar .totals {
margin-left:4px;white-space:nowrap}
.select-toggle,.source-change {
display:block;width:auto!important;padding:0 8px!important}
@media(max-width:520px) {
.topbar:has(#update:not([hidden])) .brand {
display:none}
#update div {
max-width:75vw}
.connection {
font-size:0;gap:0}
.intro {
grid-template-columns:minmax(0,1fr) min(38%,132px)}
.intro h1 {
align-self:center;font-size:clamp(26px,7.8vw,34px)}
.intro picture {
grid-row:1}
.source-grid {
grid-column:1/-1}
.toolbar {
column-gap:2px}
.toolbar select {
flex:1 1 100%}
.toolbar .totals {
margin-left:0}
.structure-file-path {
overflow:visible;text-overflow:clip;white-space:normal;overflow-wrap:anywhere}
.connection-row {
grid-template-columns:auto auto auto minmax(0,1fr);grid-template-areas:"kind type status ." "target target target target";gap:2px 8px;padding-top:5px;padding-bottom:5px}
.connection-kind {
grid-area:kind}
.connection-target-wrap {
grid-area:target}
.connection-type {
grid-area:type}
.connection-status {
grid-area:status}
.connection-evidence li {
align-items:stretch;flex-direction:column;padding-left:12px}
.open-in-diff,.ask-tutor-evidence {
width:100%;min-height:var(--control-h-touch)}
}
.diff-scroll {
overflow:visible}
.structure-section {
padding-left:8px;padding-right:8px}
.structure-neighbours {
min-height:var(--control-h-touch)}
.connection-row {
min-height:var(--control-h-touch)}
.file-head {
top:var(--filehead-top);min-height:var(--control-h-touch);height:var(--control-h-touch)}
.diff-row {
font-size:12px;line-height:24px}
.ask-open {
display:none}
.tutor.open {
margin:10px 8px;scroll-margin-top:calc(var(--filehead-top) + 90px);overflow-wrap:anywhere}
.tutor[role="dialog"].open {
position:fixed;inset:0;z-index:50;overflow:auto;margin:0;border-radius:0}
body:has(.tutor.open) .mobile-ask {
display:none}
.diff-row[data-row] {
min-height:var(--control-h-touch);align-items:center;scroll-margin-top:calc(var(--topbar-h) + 48px)}
.line-no,button.line-select {
min-height:var(--control-h-touch);align-items:center}
.field :is(select,input,textarea) {
font-size:16px}
.tutor button,.rail button {
min-height:var(--control-h-touch)}
.close-dialog {
display:block;min-height:var(--control-h-touch)}
.log-section {
scroll-margin-top:var(--filehead-top)}
.line-action {
top:6px}
.mobile-ask {
display:block;position:fixed;z-index:30;left:12px;right:12px;bottom:12px;min-height:48px;box-shadow:0 4px 18px #000;background:var(--marble);color:var(--on-marble);font-weight:500;overflow:hidden;text-overflow:ellipsis}
.mobile-ask:disabled {
opacity:1}
.structure-error-card button,.structure-partial summary,.open-in-diff,.ask-tutor-evidence {
min-height:var(--control-h-touch)}
.structure-partial summary {
padding:8px 4px}
.source-actions button {
flex:1}
.field select,.field input,.field textarea {
min-height:var(--control-h-touch)}
}

@media(prefers-reduced-motion:reduce) {
*,*:before,*:after {
animation:none!important;transition:none!important;scroll-behavior:auto!important}
}
`;
