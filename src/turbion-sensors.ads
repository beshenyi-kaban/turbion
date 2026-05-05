--  Sensor acquisition and channel voting.
--
--  Three independent speed channels (A/B/C) feed the governor.  The
--  median of the three is used while all three agree within the
--  Disagreement_RPM threshold; if one channel deviates it is marked
--  bad and the loop falls back to the average of the remaining two.
--
--  The vibration channels (BN-3500 style, 4-20 mA proximity probes)
--  use the same 2oo3 logic.  RTDs use Callendar-Van Dusen.

with Turbion.Types; use Turbion.Types;

package Turbion.Sensors is

   --  ------------------------------------------------------------------
   --  Speed sensors
   --  ------------------------------------------------------------------

   type Channel_Id is (CH_A, CH_B, CH_C);

   type Channel_Status is record
      Healthy   : Boolean := True;
      Last_Good : RPM_Type := 0.0;
      Fault_Ms  : Millis  := 0;
   end record;

   type Speed_Triplex is record
      Reading : array (Channel_Id) of RPM_Type;
      Status  : array (Channel_Id) of Channel_Status;
   end record;

   --  Maximum cross-channel disagreement before a channel is marked bad.
   Disagreement_RPM : constant := 5.0;

   --  Returns the voted speed and updates Status in-place.  When fewer
   --  than two healthy channels remain, Voted is set to the last good
   --  reading and Quorum_Lost is True (the caller is then expected to
   --  trip the unit on next scan).
   procedure Vote_Speed
     (Triplex     : in out Speed_Triplex;
      Voted       : out RPM_Type;
      Quorum_Lost : out Boolean);

   --  ------------------------------------------------------------------
   --  Frequency-from-tachometer
   --  ------------------------------------------------------------------

   --  Rotor magnetic-pickup teeth count.  60 teeth -> 1 pulse / electrical
   --  degree at 60 Hz.  Configurable per machine.
   type Tach_Config is record
      Teeth_Per_Rev   : Positive := 60;
      Counter_Hz      : Long_Float := 1.0E6;  --  reference clock
   end record;

   --  Convert a measured pulse-period (in counter ticks) to RPM.
   --  Pulse_Ticks must be the time between successive *rising* edges.
   function Pulse_To_RPM
     (Cfg         : Tach_Config;
      Pulse_Ticks : Long_Float) return RPM_Type;

   --  ------------------------------------------------------------------
   --  Vibration (proximity probe, 4-20 mA -> microns peak-to-peak)
   --  ------------------------------------------------------------------

   --  Default scaling: 4 mA = 0 um, 20 mA = 250 um pp (8 mil).
   function Vibration_From_Ma
     (Ma     : Long_Float;
      Lo_Um  : Long_Float := 0.0;
      Hi_Um  : Long_Float := 250.0) return Long_Float;

   --  ------------------------------------------------------------------
   --  RTD (Pt100, Callendar-Van Dusen, IEC 60751)
   --  ------------------------------------------------------------------

   --  Compute temperature in deg C from Pt100 resistance (ohms).
   --  Valid for 0 .. 850 deg C (positive branch only).
   function Pt100_To_DegC (R_Ohms : Long_Float) return DegC_Type;

   --  ------------------------------------------------------------------
   --  Generic moving-average filter
   --  ------------------------------------------------------------------

   type MA_Filter (Window : Positive) is private;

   procedure MA_Push (F : in out MA_Filter; X : Long_Float);
   function  MA_Mean (F : MA_Filter) return Long_Float;
   procedure MA_Reset (F : in out MA_Filter);

private

   type Float_Array is array (Positive range <>) of Long_Float;

   type MA_Filter (Window : Positive) is record
      Buf  : Float_Array (1 .. Window) := (others => 0.0);
      Sum  : Long_Float := 0.0;
      Idx  : Positive   := 1;
      Full : Boolean    := False;
   end record;

end Turbion.Sensors;
