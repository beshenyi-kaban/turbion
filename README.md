# turbion

Ada 2012 library implementing the control kernel of an electro-hydraulic
steam-turbine governor: speed-load droop, multi-channel speed voting,
electrical overspeed trip (OST), main-steam valve servo, automatic
synchroniser, cold-start sequencer with critical-speed dwell limits,
master trip latch with first-out logging, and a Modbus TCP register
map for HMI/DCS integration.

The library is suitable for utility-scale steam units (200-800 MW
class, 50/60 Hz) and follows a Ravenscar-style runtime profile: no
dynamic allocation in the control path, no protected-object queues
beyond what Ravenscar permits, deterministic worst-case execution.

## Architecture

```
                     +------------------------------------+
                     |             turbion.ads             |
                     +------------------------------------+
                                    |
   +-------------+   +-----------+  |   +------------+   +-----------+
   |  Sensors    |<--|  Types    |--+-->|   PID      |-->|  Valves   |
   |  (vote 2oo3,|   |  (Q15/Q31,|      | (anti-WU,  |   | (slew,    |
   |   RTD, MA)  |   |   sat ops)|      |  D on PV)  |   |  deadband)|
   +-------------+   +-----------+      +------------+   +-----------+
          \                                                  /
           v                                                v
       +--------+   +-------------+   +----------+   +----------+
       |  Sync  |   | Overspeed   |   | Droop    |   | Sequencer|
       +--------+   +-------------+   +----------+   +----------+
                              \              |
                               v             v
                              +------------------+
                              |   Interlocks /   |
                              |   Trip latch +   |
                              |   SOE recorder   |
                              +------------------+
                                       |
                                       v
                              +------------------+
                              |   Modbus TCP     |
                              +------------------+
```

The fast control loop (`Turbion.Governor.Step`) runs on a 10 ms
period; the slow loop (Modbus polling, sequencer state machine, file
flushing) runs on 50 ms. The two loops communicate through the SOE
ring buffer and a small set of holding registers.

## Build

```
gprbuild -P turbion.gpr -XBUILD_MODE=release
```

A coverage build is available with `-XBUILD_MODE=coverage`.

## Layout

| Path                          | Contents                          |
|-------------------------------|-----------------------------------|
| `src/turbion.ads`             | Root, version, cycle constants    |
| `src/turbion-types.*`         | Q15/Q31 fixed-point, units        |
| `src/turbion-sensors.*`       | Speed voting, RTD, vibration, MA  |
| `src/turbion-pid.*`           | Discrete PID                      |
| `src/turbion-droop.*`         | Speed-load characteristic         |
| `src/turbion-valves.*`        | MSV / control valve servo         |
| `src/turbion-overspeed.*`     | Electrical OST                    |
| `src/turbion-sync.*`          | Auto-synchroniser                 |
| `src/turbion-interlocks.*`    | Trip latch, first-out             |
| `src/turbion-soe.*`           | Sequence-of-events recorder       |
| `src/turbion-sequencer.*`     | Cold-start state machine          |
| `src/turbion-governor.*`      | Top-level Step()                  |
| `src/protocols/turbion-modbus.*` | Modbus TCP server              |
| `tests/test_main.adb`         | In-tree test driver               |

## License

Internal / commercial.
