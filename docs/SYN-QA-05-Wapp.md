# QA05 — Earley laboratory within the integrated Wapp

The accessible GitHub revision `5cd945a` remains pre-QA04. New files target the QA04-delivered Fuddle/Native contracts; the guarded integration requires their anchors and `#sl-response` in View.elm. Do not replace local QA04 files using stale source. If preflight fails, inspect the current integrated files and merge `ci/edits.json` replacements individually. These are plain before/after strings, with one expected occurrence. Maintain the team's conventions if local formatting differs.

New module `SyntaxLab.Earley` returns lists of HTML children. View wraps the children in the existing `frame`, then `R.Forward` returns it to EasyWordy, which wraps the response in `sl-response`. Do not give the returned frame the transport target ID. No changes to `BuildPage`, `MainFrame`, `RootLayout`, `DynRoutes`, plugin ABI, Native HTTP manager or shared easyWordy runtime. No new browser script.

Routes:

| Fuddle route | Native action | HTTP route |
|---|---|---|
| slEarley | none | none |
| slEarleyProbe | syntaxlab.app.earleyProbe | POST /v1/earley-probe |
| slEarleyHistory | syntaxlab.app.earleyHistory | POST /v1/earley-history |

The form uses `Mx.invokeWithSwap "#sl-response"` to produce `ws-send`, `hx-headers` with `mid`, `hx-target`, and `hx-swap`. Fields are decoded by the existing `R.formParamsP`/`paramsDecoder`; ints converted by existing `IntField`, scope recent is explicit so formFields is non-null. The existing `registration` composes `ExecNative`, continuation `slEarleyProbe.reply` or `slEarleyHistory.reply`, and `R.resultParser` for the Native `{ok,data}` envelope. All content is rendered via `Html.String`, not client-side DOM construction. A matched negative is displayed as zero trees, while unavailable values use `Not measured`. All measurements come from the server, not precomputed data in Elm.

## Live acceptance

1. Merge `Support/qa05-functions.yaml` into the real Wapp registration. Build the existing Native library and Fuddle `DynRoutes`, regenerate the page if needed, load the plugin and refresh host registration.
2. Open via the existing EasyWordy transport-session mechanism. Select Earley laboratory from the frame. Inspect the websocket message: HEADERS.mid slEarley, HX-Target sl-response. No Native call for this view.
3. Choose catalan, input `a a a a`, 200000 steps. Inspect the send: HEADERS.mid slEarleyProbe, HX-Target sl-response, formFields fixture/input/stepLimit. Native receives those three typed JSON fields. The server returns a record with expected and observed 5 if qualification succeeds; inspect error diagnostic if not.
4. Choose binary and `b a`: expected/observed 0, status matched. Choose catalan with 7 a and stepLimit 1: status resource-limit, observed Not measured. Verify persisted history via the explicit recent form. A repeated probe is a new experiment.
5. Check `document.querySelectorAll('#sl-response').length` and `document.querySelectorAll('#sl-workspace').length` are both 1 after each reply. Check no new HTTP request from browser to SyntaxLab. Existing host-owned transport SID remains as before. No app-level security or user model added.
6. Return to the QA04 Workbench and QA03 monitoring; verify previously qualified routes still work. Actual installed Fuddle library/runtime are the acceptance authority. No live browser qualification was possible here.
