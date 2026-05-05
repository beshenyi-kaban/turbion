--  Root package.  The library provides the building blocks of a
--  turbine-generator electro-hydraulic governor:
--
--     Sensors      -- speed, vibration, temperature acquisition + voting
--     PID          -- discrete velocity / positional PID
--     Droop        -- speed-load (per-unit) characteristic
--     Valves       -- main steam / control / intercept valve servo
--     Overspeed    -- electrical OST + mechanical-bolt arming
--     Sync         -- automatic synchroniser (slip, phase, voltage match)
--     Sequencer    -- startup ramp (turning gear -> roll -> sync)
--     Interlocks   -- trip latch, first-out logging
--     SOE          -- 1 ms sequence-of-events recorder
--     Modbus       -- TCP register map for HMI / DCS bridge
--
--  Units convention: SI throughout, with the exception of speed
--  (always RPM at the public boundary; rad/s internally), and pressure
--  (bar gauge externally; Pa absolute internally).  Every conversion
--  goes through Turbion.Types so the choice can be revisited later.

pragma Profile (Ravenscar);
pragma Pure (Turbion);

package Turbion is

   Library_Version : constant String := "0.7.4";

   --  Cycle period of the fast control loop (governor PID, OST scan).
   --  The slow loop (sequencer, Modbus) runs at 50 ms.
   Fast_Cycle_Ms : constant := 10;
   Slow_Cycle_Ms : constant := 50;

end Turbion;
