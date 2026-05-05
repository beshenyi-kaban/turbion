--  Top-level governor: ties the speed PID, droop, valve servo and
--  trip latch into a single Step() entry point that the periodic task
--  in the runtime calls every Fast_Cycle_Ms.
--
--  Inputs / outputs are passed via the Frame record so the package
--  remains stateless from the caller's perspective; internal state is
--  kept in the Governor record below.

with Turbion.Types;       use Turbion.Types;
with Turbion.Sensors;     use Turbion.Sensors;
with Turbion.PID;
with Turbion.Droop;
with Turbion.Valves;
with Turbion.Overspeed;
with Turbion.Interlocks;

package Turbion.Governor is

   type Mode is (Off, Turning_Gear, Rolling, Synchronising, On_Line, Tripped);

   type Frame is record
      Triplex     : Speed_Triplex;
      F_Bus_Hz    : Hz_Type   := 60.0;
      P_Gen_MW    : MW_Type   := 0.0;
      P_Ref_MW    : MW_Type   := 0.0;
      MSV_Pos     : Percent_Type := 0.0;
      Vac_Bar     : Bar_Type  := -0.95;
      Vib_Um      : Long_Float := 0.0;
      Oil_Bar     : Bar_Type  := 2.0;
      Brg_T       : DegC_Type := 60.0;
      Reset_Press : Boolean   := False;
      Now_Ms      : Millis    := 0;
   end record;

   type Output is record
      MSV_Demand : Percent_Type := 0.0;
      Mode_Out   : Mode := Off;
      Tripped    : Boolean := False;
   end record;

   type Governor is private;

   procedure Initialise (G : out Governor);

   procedure Step
     (G   : in out Governor;
      In_F : in out Frame;
      Out_F : out Output);

   --  Operator commands.
   procedure Request_Mode (G : in out Governor; M : Mode);
   procedure Set_Load_Setpoint (G : in out Governor; P_MW : MW_Type);

private

   type Governor is record
      M           : Mode := Off;
      Speed_PID   : Turbion.PID.Controller;
      Droop_Cfg   : Turbion.Droop.Droop_Config;
      MSV         : Turbion.Valves.Valve_State;
      MSV_Cfg     : Turbion.Valves.Valve_Config;
      OST_Cfg     : Turbion.Overspeed.OST_Config;
      OST         : Turbion.Overspeed.OST_State;
      Trip_Latch  : Turbion.Interlocks.Latch;
      Load_SP_MW  : MW_Type := 0.0;
      Speed_SP_RPM : RPM_Type := 0.0;
   end record;

end Turbion.Governor;
