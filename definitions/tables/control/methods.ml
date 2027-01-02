open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Control_methods

let v =
  Author.table "control" "methods" ~stamp
    {
      comment =
        "The control API's methods and notifications: what `xynolog control` \
         serves, over JSON-RPC 2.0, one message per line on stdin and stdout. \
         Each method names the schema of its params and of its result, and \
         each notification the schema of its params, by the schema's $id; each \
         is a schema of control/. the consumer-owned generator generates the \
         launcher's Go types and Desktop's TypeScript types from this table \
         and the schemas it names, and the schemas themselves for both sides \
         to validate against. contract/LAUNCHER-CONTROL.md is the contract's \
         prose. `errorData`: the schema of a failed request's error data. \
         `exclusive`: the request waits for its turn, and holds every other \
         exclusive request off while it has it. `givesUpTurn`: it gives up its \
         turn before it is answered, and goes on beside the next. `sends`: \
         every notification a request of the method may send.";
      api_version = "https://xynolog.org/protocol/ApiVersion.json";
      error_data = "https://xynolog.org/protocol/ErrorData.json";
      methods =
        [
          {
            name = "launcher.about";
            params = "https://xynolog.org/protocol/AboutParams.json";
            result = "https://xynolog.org/protocol/AboutResult.json";
            exclusive = false;
            gives_up_turn = false;
            sends = [];
            docs =
              "What the launcher is: its version and the API versions it \
               speaks. It reads none of the machine's state.";
          };
          {
            name = "runtimes.status";
            params = "https://xynolog.org/protocol/RuntimesStatusParams.json";
            result = "https://xynolog.org/protocol/RuntimesStatusResult.json";
            exclusive = false;
            gives_up_turn = false;
            sends = [];
            docs =
              "Each container runtime the launcher drives: whether this \
               machine has it, and whether it answers, every one asked at once \
               and each within 10 seconds; and the machine's choice. A start \
               asks its runtime the same way before it reads a secret.";
          };
          {
            name = "runtime.start";
            params = "https://xynolog.org/protocol/RuntimeStartParams.json";
            result = "https://xynolog.org/protocol/RuntimeStartResult.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs =
              "Start a container runtime this machine has, and answer once it \
               answers, or fail after 120 seconds: xynolog runtime start. A \
               runtime the launcher cannot start (another vendor's docker, a \
               daemon the system's service manager runs) is refused with \
               control.runtime-not-startable, and its message says how.";
          };
          {
            name = "roots.list";
            params = "https://xynolog.org/protocol/RootsListParams.json";
            result = "https://xynolog.org/protocol/RootsListResult.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs = "Every knowledge base this machine knows: xynolog roots.";
          };
          {
            name = "roots.init";
            params = "https://xynolog.org/protocol/RootsInitParams.json";
            result = "https://xynolog.org/protocol/RootsInitResult.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs =
              "Create and register a new local knowledge base: xynolog init.";
          };
          {
            name = "roots.forget";
            params = "https://xynolog.org/protocol/RootsForgetParams.json";
            result = "https://xynolog.org/protocol/RootsForgetResult.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs = "Remove one registry row, and no file: xynolog forget.";
          };
          {
            name = "status.snapshot";
            params = "https://xynolog.org/protocol/StatusSnapshotParams.json";
            result = "https://xynolog.org/protocol/StatusSnapshotResult.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs =
              "Each knowledge base's stack, and the services they share: \
               xynolog status. A service under a runtime that does not answer \
               reads unknown, and is not inspected.";
          };
          {
            name = "stack.start";
            params = "https://xynolog.org/protocol/StackStartParams.json";
            result = "https://xynolog.org/protocol/StackStartResult.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs =
              "Start a stack, or some of its services: xynolog start. Before \
               it reads a secret, it asks its runtime as runtimes.status does, \
               and refuses with control.runtime-not-running or \
               control.runtime-not-answering when the runtime does not answer, \
               and with control.image-missing when an image the stack's \
               documents name as built on this machine is not here.";
          };
          {
            name = "stack.stop";
            params = "https://xynolog.org/protocol/StackStopParams.json";
            result = "https://xynolog.org/protocol/StackStopResult.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs = "Stop a stack, or some of its services: xynolog stop.";
          };
          {
            name = "auth.login";
            params = "https://xynolog.org/protocol/AuthLoginParams.json";
            result = "https://xynolog.org/protocol/AuthLoginResult.json";
            exclusive = true;
            gives_up_turn = true;
            sends = [ "notifications/progress"; "notifications/userAction" ];
            docs =
              "Sign in at the issuer a stack's knowledge base trusts, by the \
               device grant, and keep the session in the launcher's store: \
               xynolog login. Exclusive until it has sent the device code; the \
               wait for the person is not.";
          };
          {
            name = "auth.logout";
            params = "https://xynolog.org/protocol/AuthLogoutParams.json";
            result = "https://xynolog.org/protocol/AuthLogoutResult.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs = "End the launcher's session for a stack: xynolog logout.";
          };
          {
            name = "identity.useradd";
            params = "https://xynolog.org/protocol/IdentityUseraddParams.json";
            result = "https://xynolog.org/protocol/IdentityUseraddResult.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs =
              "Create an account in a local knowledge base's launcher-managed \
               Keycloak realm: xynolog useradd. A supplied password is secret \
               request data and is never narrated or persisted; a generated \
               password is returned once in the result.";
          };
          {
            name = "identity.users.list";
            params = "https://xynolog.org/protocol/IdentityUsersListParams.json";
            result = "https://xynolog.org/protocol/IdentityUsersListResult.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs =
              "List accounts in one local knowledge base's launcher-managed \
               Keycloak realm. Passwords and tokens are never returned.";
          };
          {
            name = "identity.workers.list";
            params =
              "https://xynolog.org/protocol/IdentityWorkersListParams.json";
            result =
              "https://xynolog.org/protocol/IdentityWorkersListResult.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs =
              "List the workers other people run that one local knowledge \
               base's launcher-managed Keycloak realm lets in: xynolog \
               identity workers. A worker is not listed as a person, and no \
               key is returned.";
          };
          {
            name = "identity.workers.grant";
            params =
              "https://xynolog.org/protocol/IdentityWorkersGrantParams.json";
            result =
              "https://xynolog.org/protocol/IdentityWorkersGrantResult.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs =
              "Let in a worker somebody else runs, by the public half of its \
               key: xynolog identity grant. Granting a name again gives its \
               account the key stated.";
          };
          {
            name = "identity.workers.revoke";
            params =
              "https://xynolog.org/protocol/IdentityWorkersRevokeParams.json";
            result =
              "https://xynolog.org/protocol/IdentityWorkersListResult.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs =
              "Take a worker somebody else runs out of the realm, account and \
               all, and answer those that remain: xynolog identity revoke.";
          };
          {
            name = "workers.list";
            params = "https://xynolog.org/protocol/WorkersListParams.json";
            result = "https://xynolog.org/protocol/WorkersListResult.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs =
              "The workers this machine can run, whoever defines each, with \
               the knowledge bases each is switched on for: xynolog worker \
               list.";
          };
          {
            name = "workers.add";
            params = "https://xynolog.org/protocol/WorkersAddParams.json";
            result = "https://xynolog.org/protocol/MachineWorker.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs =
              "Add a worker this machine provides, with a key of its own and \
               the models it is given: xynolog worker add. It does not run \
               yet, and is off at every knowledge base that has started \
               before: xynolog worker kb add switches it on.";
          };
          {
            name = "workers.remove";
            params = "https://xynolog.org/protocol/WorkersRemoveParams.json";
            result = "https://xynolog.org/protocol/WorkersListResult.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs =
              "Remove a worker this machine provides, and answer those that \
               remain: xynolog worker remove. It is stopped, gives back what \
               it holds wherever a stack runs, its accounts here are locked, \
               and its key is destroyed. What it did stays in each record \
               under its name.";
          };
          {
            name = "workers.give";
            params = "https://xynolog.org/protocol/WorkersGiveParams.json";
            result = "https://xynolog.org/protocol/MachineWorker.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs =
              "Switch a worker on for one local knowledge base: xynolog worker \
               kb add. Where that stack runs, the worker has its account and \
               works there when this is answered; where it does not, from its \
               next start.";
          };
          {
            name = "workers.withdraw";
            params = "https://xynolog.org/protocol/WorkersWithdrawParams.json";
            result = "https://xynolog.org/protocol/MachineWorker.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs =
              "Switch a worker off for one local knowledge base: xynolog \
               worker kb remove. It gives back what it holds there and its \
               account there is locked, at once where that stack runs, and \
               otherwise when it next starts. At an issuer somebody else runs, \
               its account is theirs to lock, and a warning in the progress \
               says so. Switched on again, it is the same worker in the \
               record.";
          };
          {
            name = "logs.follow";
            params = "https://xynolog.org/protocol/LogsFollowParams.json";
            result = "https://xynolog.org/protocol/LogsFollowResult.json";
            exclusive = true;
            gives_up_turn = true;
            sends = [ "notifications/progress"; "notifications/log" ];
            docs =
              "Follow a stack's service logs until the client cancels or every \
               source ends: xynolog logs. Exclusive while it finds the \
               containers; the follow is not.";
          };
          {
            name = "settings.list";
            params = "https://xynolog.org/protocol/SettingsListParams.json";
            result = "https://xynolog.org/protocol/SettingsListResult.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs = "Every setting the launcher keeps: xynolog settings.";
          };
          {
            name = "settings.get";
            params = "https://xynolog.org/protocol/SettingsGetParams.json";
            result = "https://xynolog.org/protocol/Setting.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs = "One setting: xynolog settings <name>.";
          };
          {
            name = "settings.set";
            params = "https://xynolog.org/protocol/SettingsSetParams.json";
            result = "https://xynolog.org/protocol/Setting.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs =
              "Set a setting, checked as a start would check it: xynolog \
               settings <name> <value>.";
          };
          {
            name = "settings.unset";
            params = "https://xynolog.org/protocol/SettingsUnsetParams.json";
            result = "https://xynolog.org/protocol/Setting.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs =
              "Return a setting to its default: xynolog settings <name> \
               --unset.";
          };
          {
            name = "settings.path";
            params = "https://xynolog.org/protocol/SettingsPathParams.json";
            result = "https://xynolog.org/protocol/SettingsPathResult.json";
            exclusive = true;
            gives_up_turn = false;
            sends = [];
            docs =
              "Where a machine document is: xynolog settings <document> --path.";
          };
          {
            name = "service.host";
            params = "https://xynolog.org/protocol/ServiceHostParams.json";
            result = "https://xynolog.org/protocol/ServiceHostResult.json";
            exclusive = false;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs =
              "Where this machine and a run's instance meet under a runtime: \
               the host address an instance's ports are published on and its \
               dials of this machine go to. A caller asks it before it writes \
               an instance's document.";
          };
          {
            name = "service.run";
            params = "https://xynolog.org/protocol/ServiceRunParams.json";
            result = "https://xynolog.org/protocol/ServiceRunResult.json";
            exclusive = true;
            gives_up_turn = true;
            sends =
              [
                "notifications/progress";
                "notifications/serviceStarted";
                "notifications/serviceOutput";
              ];
            docs =
              "Run one instance of a knowledge base's own service once, from \
               the image its stack documents name, unsupervised, on the \
               caller's document, arguments, environment and mounts, and \
               answer when it exits: xynolog run. Exclusive until its \
               container runs; the wait for its exit is not.";
          };
          {
            name = "service.signal";
            params = "https://xynolog.org/protocol/ServiceSignalParams.json";
            result = "https://xynolog.org/protocol/ServiceSignalResult.json";
            exclusive = false;
            gives_up_turn = false;
            sends = [ "notifications/progress" ];
            docs =
              "Send a run's instance SIGTERM, then SIGKILL if it outlives 30 \
               seconds, or SIGKILL at once: xynolog signal.";
          };
        ];
      notifications =
        [
          {
            name = "notifications/progress";
            from = Launcher;
            params = "https://xynolog.org/protocol/Progress.json";
            docs = "A line of what a request is doing.";
          };
          {
            name = "notifications/userAction";
            from = Launcher;
            params = "https://xynolog.org/protocol/UserAction.json";
            docs = "A sign-in waits for a person to enter a code.";
          };
          {
            name = "notifications/log";
            from = Launcher;
            params = "https://xynolog.org/protocol/LogRecord.json";
            docs = "A line a followed service wrote.";
          };
          {
            name = "notifications/serviceStarted";
            from = Launcher;
            params = "https://xynolog.org/protocol/ServiceStarted.json";
            docs = "A run's instance is running.";
          };
          {
            name = "notifications/serviceOutput";
            from = Launcher;
            params = "https://xynolog.org/protocol/ServiceOutput.json";
            docs = "A line a run's instance wrote.";
          };
          {
            name = "notifications/cancelled";
            from = Client;
            params = "https://xynolog.org/protocol/Cancelled.json";
            docs = "The client gives up on a request.";
          };
        ];
    }
