module SyntaxLab.Config exposing (appId, apiHost, wsPath, wsUrl)
import Options exposing (RenderOptions)

appId : String
appId = "470e3f7a-25b8-48cf-8db3-56d14cc9f455"

apiHost : String
apiHost = "ledna:8885"

wsPath : String
wsPath = "/ezwd/stream?sid={sid}"

wsUrl : RenderOptions -> String
wsUrl options =
    (if options.secureHttp then "wss://" else "ws://") ++ apiHost ++ wsPath
