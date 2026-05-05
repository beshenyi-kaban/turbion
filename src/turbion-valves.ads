--  Main steam / control / intercept valve servo loop.
--
--  Each valve has a position feedback (LVDT, 0..100 %) and a coil
--  drive (current proportional to demanded velocity).  The servo runs
--  at the fast cycle (10 ms).  A symmetric +/- 0.5 % deadband around
--  the setpoint suppresses servo dither once the valve is on station.
--
--  Travel limits are enforced after the deadband: a valve commanded
--  beyond [Pos_Min, Pos_Max] is clamped and the saturated flag is
--  raised so the upstream PID can apply anti-windup tracking.

with Turbion.Types; use Turbion.Types;

package Turbion.Valves is

   type Valve_State is record
      Position   : Percent_Type := 0.0;   --  measured, %
      Demand     : Percent_Type := 0.0;   --  commanded, %
      Drive_Ma   : Long_Float   := 0.0;   --  coil current, mA
      Saturated  : Boolean      := False;
      Stuck_Ms   : Millis       := 0;
   end record;

   type Valve_Config is record
      Pos_Min        : Percent_Type := 0.0;
      Pos_Max        : Percent_Type := 100.0;
      Slew_Pct_S     : Long_Float   := 200.0;  --  max slew, %/s
      Deadband_Pct   : Long_Float   := 0.5;    --  +/- around demand
      Coil_Gain      : Long_Float   := 4.0;    --  mA per %/s of error
      Stuck_Limit_Ms : Millis       := 500;    --  no movement -> stuck
   end record;

   --  Step the servo by Dt_S seconds.  New_Demand is the upstream
   --  command (e.g. from the speed PID) in %; Measured_Pos is the
   --  LVDT reading.  Drive_Ma is what the caller pushes to the DAC.
   procedure Step
     (Cfg          : Valve_Config;
      St           : in out Valve_State;
      New_Demand   : Percent_Type;
      Measured_Pos : Percent_Type;
      Dt_S         : Long_Float);

   --  Force the valve fully closed (trip).  Used by the OST and the
   --  interlock latch.  Idempotent.
   procedure Trip_Closed (St : in out Valve_State);

end Turbion.Valves;
