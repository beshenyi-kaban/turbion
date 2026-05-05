--  Overspeed Trip (OST).
--
--  Two independent paths protect the machine from runaway:
--
--    * Electrical OST: software trip at 110 % of rated speed
--      (e.g. 3960 RPM on a 60 Hz, 2-pole machine), implemented in
--      this module.  De-energise-to-trip relay logic; the trip latch
--      is cleared only after speed has dropped below 95 % of rated
--      AND the operator has acknowledged on the HMI.
--
--    * Mechanical OST: a centrifugal bolt at ~111 % rated, fully
--      independent of software.  This module exposes a status read
--      only; arming is hydraulic.
--
--  The electrical path is voted 2oo3 against the speed triplex.

with Turbion.Types;   use Turbion.Types;
with Turbion.Sensors; use Turbion.Sensors;

package Turbion.Overspeed is

   type OST_Config is record
      Rated_RPM      : RPM_Type := 3600.0;
      Trip_Pct       : Long_Float := 110.0;     --  % of rated
      Reset_Pct      : Long_Float := 95.0;
   end record;

   type OST_State is record
      Tripped     : Boolean := False;
      Acked       : Boolean := False;
      Last_Trip_Ms : Millis := 0;
      Reason      : String (1 .. 32) := (others => ' ');
   end record;

   procedure Step
     (Cfg     : OST_Config;
      Triplex : in out Speed_Triplex;
      St      : in out OST_State;
      Now_Ms  : Millis);

   --  Operator acknowledge.  Effective only once speed has dropped
   --  below Reset_Pct of rated; calling it earlier sets Acked = True
   --  but the latch will not clear until the speed condition is met.
   procedure Acknowledge (St : in out OST_State);

end Turbion.Overspeed;
