--  Trip latch and first-out logging.
--
--  Any of the following inputs latches the master trip:
--
--     * Overspeed (electrical or mechanical bolt)
--     * Low condenser vacuum
--     * High bearing vibration  (>  150 um pp peak)
--     * Low lube-oil pressure
--     * High thrust bearing temperature
--     * Loss of speed quorum
--     * External (operator e-stop or unit master trip)
--
--  Once latched, the trip is held until *all* causes have cleared and
--  the operator presses Reset on the HMI.  The first cause to assert
--  is recorded as the "first out" and reported in the SOE log.

with Turbion.Types; use Turbion.Types;

package Turbion.Interlocks is

   type Cause is
     (None,
      Overspeed,
      Low_Vacuum,
      High_Vibration,
      Low_Oil_Press,
      High_Bearing_Temp,
      Quorum_Lost,
      External);

   type Cause_Set is array (Cause) of Boolean
     with Default_Component_Value => False;

   type Latch is record
      Tripped     : Boolean    := False;
      First_Out   : Cause      := None;
      First_Out_Ms : Millis    := 0;
      Causes      : Cause_Set;
   end record;

   procedure Update
     (L            : in out Latch;
      Active       : Cause_Set;
      Now_Ms       : Millis;
      Reset_Press  : Boolean);

end Turbion.Interlocks;
