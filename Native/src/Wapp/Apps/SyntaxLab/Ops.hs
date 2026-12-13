{-# LANGUAGE OverloadedStrings #-}
module Wapp.Apps.SyntaxLab.Ops (NativeLibFunction,Action(..),operation) where
import qualified Data.Aeson as A
import qualified Data.ByteString.Lazy as Lbs
import Data.Text (Text)
import qualified Hasql.Pool as P
import Network.HTTP.Client (Manager,newManager,defaultManagerSettings)
import System.Environment (lookupEnv)
import System.IO.Unsafe (unsafePerformIO)
import SyntaxLab.Integration.ServiceClient (postValue)

type NativeLibFunction = P.Pool -> (A.Value,Maybe Text) -> IO (Either String Lbs.ByteString)
data Action = Dashboard | CreateCorpus | SaveCase | Publish | StartRun | ReadRun | Cancel | Events | CaseHistory
pathFor :: Action -> String
pathFor Dashboard = "/v1/dashboard"
pathFor CreateCorpus = "/v1/corpora"
pathFor SaveCase = "/v1/cases"
pathFor Publish = "/v1/publish"
pathFor StartRun = "/v1/runs"
pathFor ReadRun = "/v1/run"
pathFor Cancel = "/v1/cancel"
pathFor Events = "/v1/events"
pathFor CaseHistory = "/v1/case-history"
-- One HTTP manager per loaded Native module. No application state or DB access.
{-# NOINLINE manager #-}
manager :: Manager
manager = unsafePerformIO (newManager defaultManagerSettings)
operation :: Action -> NativeLibFunction
operation action _ (raw,_) = do
  mbBase <- lookupEnv "SYNTAXLAB_URL"
  let base = maybe "http://127.0.0.1:8117" id mbBase
      problem code = A.object ["ok" A..= False,"code" A..= (code::String)]
  result <- postValue manager base (pathFor action) raw
  pure $ Right $ A.encode $ case result of
    Left err -> problem err
    Right (status,val) | status>=200 && status<300 -> A.object ["ok" A..= True,"data" A..= val]
    Right (status,val) -> A.object ["ok" A..= False,"code" A..= ("HTTP "<>show status),"detail" A..= val]
