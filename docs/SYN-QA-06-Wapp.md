# SYN-QA-06 — EasyWordy Wapp forest explorer

## Integration contract

Use the existing Fuddle `View.frame`, `Actions.registrations`, `DynRoutes`, `FunctionRouter.formParamsP`, `ExecNative`, `resultParser`, `Forward`, and Native `syntaxlab.app` namespace. `RootLayout`, `MainFrame`, `BuildPage`, shared EasyWordy runtime, `wsConnector` and monitoring implementation are unchanged. `Html.Htmx.invokeWithSwap "#sl-response" ...` is the only Wapp interaction path. EasyWordy creates the outer response element and Fuddle provides `sl-workspace` as inner content; no duplicate target IDs. No browser-side graph processing or separate HTTP channel. Native service client retains existing URL/environment and timeout settings.

| Dynamic route | Form fields | Native action | Server endpoint |
|---|---|---|---|
| slForest | none | none | local Fuddle rendering |
| slForestCapture | mode, input, countLimit | forestCapture | POST /v1/forest-capture |
| slForestRead | snapshotId, offset, nodeId, altOffset, sample | forestRead | POST /v1/forest-read |
| slForestHistory | scope | forestHistory | POST /v1/forest-history |

`nodeId=-1` selects root, `sample=-1` selects no sample; indexes are capture-scoped. Offset and alternative offset are independent. Invalid IDs return 404; invalid bounds return 400. History uses `scope=recent`. Native preserves existing success/error envelope. All source/diagnostic text uses `H.text`, not injected HTML. Use existing `.sl-diagnostic` for long preformatted output.

## User workflow

The Packed forest navigation opens a controlled fixture or actual English source capture form. Captures are bounded synchronous server operations. The subsequent page displays status, counts, ambiguity metrics, source and reference. A count-limit/work-limit is labelled as a lower bound, never as an exact count or a rejected parse. Ambiguity hotspots appear first in the node list (descending number of alternatives, tie by node ID). Each page has up to 20 nodes. Inspect a node to see category/span/diagnostics and up to 20 ordered alternatives. Head child is identified and each child is a navigation control. Node IDs and alt IDs are local to the persisted capture. The synthetic root remains directly accessible. Retained sample buttons show an exact pinned choice map and raw selected tree, not a ranked or normalised interpretation. No recomputation when browsing or revisiting history.

## Deployment and live acceptance

Merge `Support/qa06-functions.yaml` into the actual deployed definition, rebuild Native and generated Fuddle modules. Check the websocket frames have `HEADERS.mid` set to the intended route and `HX-Target=sl-response`; capture/read/history continuations resolve through `syntaxlab.app`, and response has one `sl-response` containing one `sl-workspace`. Inspect server logs to confirm only `forest-capture` invokes the parser; all navigation uses the read endpoint. Ensure prior Workbench, Earley laboratory and run monitor remain functional. If a malformed action is sent, the existing shared error screen is used. No special framework changes.

Confirm the Catalan four-token capture yields 5 exact choices, limit 2 yields lower bound 3, history reopening retains original capture ID, and selected nodes/alternatives do not get crossed between captures. Test compact and wide screen layouts. Verify English rejection is presented explicitly. Browser DOM/real WebSocket acceptance remains for the team's EasyWordy environment.
