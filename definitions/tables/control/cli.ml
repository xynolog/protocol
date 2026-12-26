open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Control_cli

let v =
  Author.table "control" "cli" ~stamp
    {
      comment =
        "Every option of the launcher commands the control API covers, and \
         what it is in the API: the params field or fields it becomes \
         (`fields`, each `<method>.<field path>`), the method it selects \
         (`method`), or why it has none (`cliOnly`). `parser` names the Go \
         function in cli/internal/launcher whose switch reads the command's \
         options; TestControlCLICensus holds each command's options there to \
         this table both ways, holds each field to its method's params schema, \
         and holds the options a control request is turned into to the fields \
         they map. A new or changed option fails the census until its row here \
         says what it is. `positionals` are the command's operands, which no \
         switch reads by name.";
      commands =
        [
          ( "about",
            {
              parser = "About";
              method_ = "launcher.about";
              positionals = None;
              flags =
                [
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "runtime",
            {
              parser = "Runtime";
              method_ = "runtime.start";
              positionals =
                Some
                  [
                    Cli_only
                      {
                        name = "start";
                        cli_only =
                          "the command's one action, which its method is";
                      };
                    Fields
                      {
                        name = "<runtime>";
                        fields = [ "runtime.start.runtime" ];
                      };
                  ];
              flags =
                [
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "roots",
            {
              parser = "Roots";
              method_ = "roots.list";
              positionals = None;
              flags =
                [
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "forget",
            {
              parser = "Forget";
              method_ = "roots.forget";
              positionals =
                Some
                  [
                    Fields
                      { name = "<path|name>"; fields = [ "roots.forget.root" ] };
                  ];
              flags =
                [
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "status",
            {
              parser = "Status";
              method_ = "status.snapshot";
              positionals = None;
              flags =
                [
                  ( "--root",
                    Fields
                      {
                        fields = [ "status.snapshot.target.root" ];
                        notes = None;
                      } );
                  ( "--repo",
                    Fields
                      {
                        fields = [ "status.snapshot.target.repo" ];
                        notes = None;
                      } );
                  ( "--runtime",
                    Fields
                      { fields = [ "status.snapshot.runtime" ]; notes = None }
                  );
                  ( "--service",
                    Cli_only
                      {
                        cli_only =
                          "narrows the report to one service; a snapshot \
                           reports every service, and a client picks the one \
                           it shows";
                      } );
                  ( "--worker",
                    Cli_only
                      {
                        cli_only =
                          "narrows the report to one worker, as --service does \
                           to one service";
                      } );
                  ( "--refresh",
                    Cli_only
                      {
                        cli_only =
                          "re-reads a codespace's identity over ssh: a repair, \
                           not a read";
                      } );
                  ( "--verbose",
                    Cli_only
                      {
                        cli_only =
                          "presentation: a snapshot always carries each \
                           knowledge base's session; the launcher's paths are \
                           settings.path's and xynolog status --verbose's";
                      } );
                  ("-v", Cli_only { cli_only = "presentation: as --verbose" });
                  ( "--billing",
                    Cli_only
                      {
                        cli_only =
                          "GitHub's monthly bill per repository, which no \
                           client of this API shows";
                      } );
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "start",
            {
              parser = "parseStart";
              method_ = "stack.start";
              positionals = None;
              flags =
                [
                  ( "--config",
                    Fields { fields = [ "stack.start.config" ]; notes = None }
                  );
                  ( "--service",
                    Fields { fields = [ "stack.start.service" ]; notes = None }
                  );
                  ( "--group",
                    Fields { fields = [ "stack.start.group" ]; notes = None } );
                  ( "--worker",
                    Fields { fields = [ "stack.start.worker" ]; notes = None }
                  );
                  ( "--root",
                    Fields
                      { fields = [ "stack.start.target.root" ]; notes = None }
                  );
                  ( "--repo",
                    Fields
                      { fields = [ "stack.start.target.repo" ]; notes = None }
                  );
                  ( "--codespace",
                    Fields
                      { fields = [ "stack.start.codespaceName" ]; notes = None }
                  );
                  ( "--machine",
                    Fields { fields = [ "stack.start.machine" ]; notes = None }
                  );
                  ( "--idle-timeout",
                    Fields
                      { fields = [ "stack.start.idleTimeout" ]; notes = None }
                  );
                  ( "--retention-period",
                    Fields
                      {
                        fields = [ "stack.start.retentionPeriod" ];
                        notes = None;
                      } );
                  ( "--runtime",
                    Fields
                      {
                        fields =
                          [ "stack.start.runtime"; "stack.start.target.kind" ];
                        notes =
                          Some
                            "--runtime codespace is a codespace target; the \
                             other values are a runtime";
                      } );
                  ( "--no-observe",
                    Fields { fields = [ "stack.start.observe" ]; notes = None }
                  );
                  ( "--ollama-cache",
                    Fields
                      { fields = [ "stack.start.ollamaCache" ]; notes = None }
                  );
                  ( "--dry-run",
                    Fields { fields = [ "stack.start.dryRun" ]; notes = None }
                  );
                  ( "--list-configs",
                    Cli_only
                      {
                        cli_only =
                          "a listing, not a start: roots.list states each \
                           present root's configs";
                      } );
                  ( "--clean-ollama",
                    Cli_only
                      {
                        cli_only =
                          "removes the Ollama model cache volume, which no \
                           client of this API offers";
                      } );
                  ( "--quiet",
                    Cli_only
                      {
                        cli_only =
                          "presentation: a client shows the progress lines it \
                           wants";
                      } );
                  ("-q", Cli_only { cli_only = "presentation: as --quiet" });
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "stop",
            {
              parser = "Stop";
              method_ = "stack.stop";
              positionals = None;
              flags =
                [
                  ( "--runtime",
                    Fields { fields = [ "stack.stop.runtime" ]; notes = None }
                  );
                  ( "--service",
                    Fields { fields = [ "stack.stop.service" ]; notes = None }
                  );
                  ( "--group",
                    Fields { fields = [ "stack.stop.group" ]; notes = None } );
                  ( "--worker",
                    Fields { fields = [ "stack.stop.worker" ]; notes = None } );
                  ( "--repo",
                    Fields
                      { fields = [ "stack.stop.target.repo" ]; notes = None } );
                  ( "--root",
                    Fields
                      { fields = [ "stack.stop.target.root" ]; notes = None } );
                  ( "--delete",
                    Fields
                      {
                        fields = [ "stack.stop.delete" ];
                        notes =
                          Some
                            "typing --delete is the person's confirmation; a \
                             request states it as deleteConfirmed, beside \
                             delete";
                      } );
                  ( "--dry-run",
                    Fields { fields = [ "stack.stop.dryRun" ]; notes = None } );
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "login",
            {
              parser = "Login";
              method_ = "auth.login";
              positionals = None;
              flags =
                [
                  ( "--repo",
                    Fields
                      { fields = [ "auth.login.target.repo" ]; notes = None } );
                  ( "--root",
                    Fields
                      { fields = [ "auth.login.target.root" ]; notes = None } );
                  ( "--runtime",
                    Fields { fields = [ "auth.login.runtime" ]; notes = None }
                  );
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "logout",
            {
              parser = "Logout";
              method_ = "auth.logout";
              positionals = None;
              flags =
                [
                  ( "--repo",
                    Fields
                      { fields = [ "auth.logout.target.repo" ]; notes = None }
                  );
                  ( "--root",
                    Fields
                      { fields = [ "auth.logout.target.root" ]; notes = None }
                  );
                  ( "--runtime",
                    Fields { fields = [ "auth.logout.runtime" ]; notes = None }
                  );
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "worker list",
            {
              parser = "workerList";
              method_ = "workers.list";
              positionals = None;
              flags =
                [
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "worker add",
            {
              parser = "workerAdd";
              method_ = "workers.add";
              positionals =
                Some
                  [
                    Fields { name = "<name>"; fields = [ "workers.add.name" ] };
                  ];
              flags =
                [
                  ( "--inference",
                    Fields
                      { fields = [ "workers.add.inference" ]; notes = None } );
                  ( "--model",
                    Fields { fields = [ "workers.add.model" ]; notes = None } );
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "worker remove",
            {
              parser = "workerRemove";
              method_ = "workers.remove";
              positionals =
                Some
                  [
                    Fields
                      { name = "<name>"; fields = [ "workers.remove.name" ] };
                  ];
              flags =
                [
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "worker kb add",
            {
              parser = "workerKBAdd";
              method_ = "workers.give";
              positionals =
                Some
                  [
                    Cli_only
                      {
                        name = "<domain>";
                        cli_only =
                          "a knowledge base somebody else runs, which no \
                           client of this API adds or removes";
                      };
                  ];
              flags =
                [
                  ( "--worker",
                    Fields { fields = [ "workers.give.name" ]; notes = None } );
                  ( "--root",
                    Fields
                      { fields = [ "workers.give.target.root" ]; notes = None }
                  );
                  ( "--gateway",
                    Cli_only
                      {
                        cli_only =
                          "the gateway of a knowledge base somebody else runs, \
                           beside its <domain>";
                      } );
                  ( "--client-id",
                    Cli_only
                      {
                        cli_only =
                          "the worker's client at a knowledge base somebody \
                           else runs, beside its <domain>";
                      } );
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "worker kb remove",
            {
              parser = "workerKBRemove";
              method_ = "workers.withdraw";
              positionals =
                Some
                  [
                    Cli_only
                      {
                        name = "<domain>";
                        cli_only =
                          "a knowledge base somebody else runs, which no \
                           client of this API adds or removes";
                      };
                  ];
              flags =
                [
                  ( "--worker",
                    Fields
                      { fields = [ "workers.withdraw.name" ]; notes = None } );
                  ( "--root",
                    Fields
                      {
                        fields = [ "workers.withdraw.target.root" ];
                        notes = None;
                      } );
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "identity workers",
            {
              parser = "identityWorkers";
              method_ = "identity.workers.list";
              positionals = None;
              flags =
                [
                  ( "--root",
                    Fields
                      {
                        fields = [ "identity.workers.list.target.root" ];
                        notes = None;
                      } );
                  ( "--config",
                    Cli_only
                      {
                        cli_only =
                          "which of the knowledge base's Inference documents \
                           to read its stack with; a request reads the one its \
                           stack runs, else the one it would start on";
                      } );
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "identity grant",
            {
              parser = "identityGrant";
              method_ = "identity.workers.grant";
              positionals =
                Some
                  [
                    Fields
                      {
                        name = "<name>";
                        fields = [ "identity.workers.grant.name" ];
                      };
                  ];
              flags =
                [
                  ( "--key",
                    Fields
                      {
                        fields = [ "identity.workers.grant.key" ];
                        notes =
                          Some
                            "the option names a file; a request carries what \
                             the file holds";
                      } );
                  ( "--root",
                    Fields
                      {
                        fields = [ "identity.workers.grant.target.root" ];
                        notes = None;
                      } );
                  ( "--config",
                    Cli_only
                      {
                        cli_only =
                          "which of the knowledge base's Inference documents \
                           to read its stack with; a request reads the one its \
                           stack runs, else the one it would start on";
                      } );
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "identity revoke",
            {
              parser = "identityRevoke";
              method_ = "identity.workers.revoke";
              positionals =
                Some
                  [
                    Fields
                      {
                        name = "<name>";
                        fields = [ "identity.workers.revoke.name" ];
                      };
                  ];
              flags =
                [
                  ( "--root",
                    Fields
                      {
                        fields = [ "identity.workers.revoke.target.root" ];
                        notes = None;
                      } );
                  ( "--config",
                    Cli_only
                      {
                        cli_only =
                          "which of the knowledge base's Inference documents \
                           to read its stack with; a request reads the one its \
                           stack runs, else the one it would start on";
                      } );
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "logs",
            {
              parser = "Logs";
              method_ = "logs.follow";
              positionals = None;
              flags =
                [
                  ( "--runtime",
                    Fields { fields = [ "logs.follow.runtime" ]; notes = None }
                  );
                  ( "--repo",
                    Fields
                      { fields = [ "logs.follow.target.repo" ]; notes = None }
                  );
                  ( "--root",
                    Fields
                      { fields = [ "logs.follow.target.root" ]; notes = None }
                  );
                  ( "--service",
                    Fields { fields = [ "logs.follow.service" ]; notes = None }
                  );
                  ( "--worker",
                    Fields { fields = [ "logs.follow.worker" ]; notes = None }
                  );
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "settings",
            {
              parser = "Settings";
              method_ = "settings.list";
              positionals =
                Some
                  [
                    Fields
                      {
                        name = "<name>";
                        fields =
                          [
                            "settings.get.name";
                            "settings.set.name";
                            "settings.unset.name";
                            "settings.path.document";
                          ];
                      };
                    Fields
                      { name = "<value>"; fields = [ "settings.set.value" ] };
                    Cli_only
                      {
                        name = "secret";
                        cli_only =
                          "the secret sources: xynolog settings secret set \
                           reads a value's pointer at the terminal, and no \
                           client of this API edits them";
                      };
                  ];
              flags =
                [
                  ( "--root",
                    Fields
                      {
                        fields =
                          [
                            "settings.list.root";
                            "settings.get.root";
                            "settings.set.root";
                            "settings.unset.root";
                          ];
                        notes = None;
                      } );
                  ("--unset", Method { method_ = "settings.unset" });
                  ( "--default",
                    Fields
                      {
                        fields =
                          [
                            "settings.get.default";
                            "settings.set.default";
                            "settings.unset.default";
                          ];
                        notes = None;
                      } );
                  ("--path", Method { method_ = "settings.path" });
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "init",
            {
              parser = "Init";
              method_ = "roots.init";
              positionals = None;
              flags =
                [
                  ( "--name",
                    Fields { fields = [ "roots.init.name" ]; notes = None } );
                  ( "--domain",
                    Fields { fields = [ "roots.init.domain" ]; notes = None } );
                  ( "--site-name",
                    Fields { fields = [ "roots.init.siteName" ]; notes = None }
                  );
                  ( "--inference",
                    Fields { fields = [ "roots.init.inference" ]; notes = None }
                  );
                  ( "--model",
                    Fields { fields = [ "roots.init.model" ]; notes = None } );
                  ( "--model-light",
                    Fields
                      { fields = [ "roots.init.modelLight" ]; notes = None } );
                  ( "--embedding",
                    Fields { fields = [ "roots.init.embedding" ]; notes = None }
                  );
                  ( "--config-name",
                    Fields
                      { fields = [ "roots.init.configName" ]; notes = None } );
                  ( "--from-template",
                    Cli_only
                      {
                        cli_only =
                          "Desktop creates a new empty local KB, not a \
                           template copy";
                      } );
                  ( "--template-ref",
                    Cli_only { cli_only = "Desktop does not copy a template" }
                  );
                  ( "--devcontainer",
                    Cli_only
                      {
                        cli_only =
                          "Desktop does not initialize development containers";
                      } );
                  ( "--anthropic-endpoint",
                    Fields
                      {
                        fields = [ "roots.init.anthropicEndpoint" ];
                        notes = None;
                      } );
                  ( "--ollama-base",
                    Fields
                      { fields = [ "roots.init.ollamaBase" ]; notes = None } );
                  ( "--ollama-registry",
                    Fields
                      { fields = [ "roots.init.ollamaRegistry" ]; notes = None }
                  );
                  ( "--no-git",
                    Cli_only
                      {
                        cli_only =
                          "Desktop initializes Git so the KB can run the full \
                           stack";
                      } );
                  ( "--yes",
                    Cli_only
                      {
                        cli_only =
                          "The machine API uses explicit params and never \
                           prompts";
                      } );
                  ( "--force",
                    Cli_only
                      { cli_only = "Desktop never overwrites an existing KB" }
                  );
                  ( "--dry-run",
                    Cli_only
                      {
                        cli_only =
                          "The machine API creates the KB; it is not a dry-run \
                           command";
                      } );
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "run",
            {
              parser = "Run";
              method_ = "service.run";
              positionals =
                Some
                  [
                    Fields
                      { name = "<service>"; fields = [ "service.run.service" ] };
                  ];
              flags =
                [
                  ( "--root",
                    Fields
                      {
                        fields = [ "service.run.target.root" ];
                        notes =
                          Some
                            "a run's target is always local and always named: \
                             the command line refuses a run without --root";
                      } );
                  ( "--runtime",
                    Fields { fields = [ "service.run.runtime" ]; notes = None }
                  );
                  ( "--instance",
                    Fields { fields = [ "service.run.instance" ]; notes = None }
                  );
                  ( "--document",
                    Fields
                      {
                        fields = [ "service.run.document" ];
                        notes =
                          Some
                            "the command line names a file, whose text becomes \
                             the document";
                      } );
                  ( "--arg",
                    Fields
                      {
                        fields = [ "service.run.args" ];
                        notes = Some "repeated, in order: each one argument";
                      } );
                  ( "--env",
                    Fields
                      {
                        fields = [ "service.run.environment" ];
                        notes =
                          Some
                            "repeated: NAME=VALUE, or NAME alone for the value \
                             in the command's own environment, which never \
                             reaches argv";
                      } );
                  ( "--mount",
                    Fields
                      {
                        fields = [ "service.run.mounts" ];
                        notes = Some "repeated";
                      } );
                  ( "--path-first",
                    Fields
                      {
                        fields = [ "service.run.pathFirst" ];
                        notes = Some "repeated, in order";
                      } );
                  ( "--publish",
                    Fields
                      {
                        fields = [ "service.run.ports" ];
                        notes = Some "repeated";
                      } );
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
          ( "signal",
            {
              parser = "Signal";
              method_ = "service.signal";
              positionals =
                Some
                  [
                    Fields
                      {
                        name = "<instance>";
                        fields = [ "service.signal.instance" ];
                      };
                    Fields
                      {
                        name = "term|kill";
                        fields = [ "service.signal.signal" ];
                      };
                  ];
              flags =
                [
                  ( "--root",
                    Fields
                      {
                        fields = [ "service.signal.target.root" ];
                        notes = None;
                      } );
                  ( "--runtime",
                    Fields
                      { fields = [ "service.signal.runtime" ]; notes = None } );
                  ("--help", Cli_only { cli_only = "help text, for a person" });
                  ("-h", Cli_only { cli_only = "help text, for a person" });
                ];
            } );
        ];
    }
