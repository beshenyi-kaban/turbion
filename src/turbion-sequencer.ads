--  Cold-start sequencer.
--
--  Walks the unit through the canonical phases:
--
--    Off  -> Turning_Gear (3-5 RPM, lubrication established)
--         -> Rolling      (acceleration through critical speeds)
--         -> Synchronising
--         -> On_Line.
--
--  Each transition has a permissive set; failing a permissive aborts
--  back to the previous state.  Critical-speed dwell times are loaded
--  from the unit data sheet (see Config.Critical_Speeds).

with Turbion.Types;     use Turbion.Types;
with Turbion.Governor;  use Turbion.Governor;

package Turbion.Sequencer is

   type Critical_Band is record
      Lo_RPM    : RPM_Type;
      Hi_RPM    : RPM_Type;
      Min_Pass_Ms : Millis;   --  must traverse band within this time
   end record;

   type Critical_Bands is array (Positive range <>) of Critical_Band;

   --  Typical 3600 RPM unit: pass the lateral critical at ~1500 RPM
   --  and the torsional at ~2400 RPM as fast as practical.
   Default_Critical : constant Critical_Bands :=
     ((Lo_RPM => 1300.0, Hi_RPM => 1700.0, Min_Pass_Ms => 5_000),
      (Lo_RPM => 2200.0, Hi_RPM => 2600.0, Min_Pass_Ms => 5_000));

   type Sequencer_State is record
      Phase           : Mode := Off;
      Phase_Entry_Ms  : Millis := 0;
      In_Critical     : Boolean := False;
      Critical_Idx    : Natural := 0;
      Critical_Entry_Ms : Millis := 0;
   end record;

   procedure Step
     (St      : in out Sequencer_State;
      Speed   : RPM_Type;
      G       : in out Governor;
      Now_Ms  : Millis;
      Bands   : Critical_Bands := Default_Critical);

end Turbion.Sequencer;
