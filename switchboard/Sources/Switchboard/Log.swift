import os

/// Switchboard's log: `log show --predicate 'subsystem == "dev.0x63616c.switchboard"' --last 10m`.
let log = Logger(subsystem: "dev.0x63616c.switchboard", category: "links")
