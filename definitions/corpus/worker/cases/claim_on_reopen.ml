open Definitions_examples
open A_worker

let v =
  case "claim-on-reopen"
    ~about:
      "a client whose stream drops says again which workers it runs once the \
       stream is open, and each that holds nothing claims once that is \
       answered, and not before"
    ~source:"Saying who works here, § Claiming"
    (starts ()
    @ [ nothing_waits "c1" ]
    @ reopens
    @ [ registers 2; quiet 200; registered 2 ]
    @ finds_nothing "c2"
    @ [ quiet 200 ])
