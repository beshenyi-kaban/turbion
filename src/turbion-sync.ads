--  Automatic synchroniser.
--
--  Closes the generator breaker when:
--     |slip|       < Slip_Hz       (typ. 0.05 Hz)
--     |voltage err| < V_Err_Pct    (typ. 5 %)
--     |phase|      < Phase_Deg     (typ. 10 deg)
--  and the slip is positive (machine slightly faster than the bus).
--  A breaker close advance compensates for breaker mechanism delay.

with Turbion.Types; use Turbion.Types;

package Turbion.Sync is

   type Sync_Config is record
      Slip_Hz_Max     : Long_Float := 0.05;
      V_Err_Pct_Max   : Long_Float := 5.0;
      Phase_Deg_Max   : Long_Float := 10.0;
      Breaker_Delay_Ms : Long_Float := 100.0;
   end record;

   type Sync_Inputs is record
      F_Gen_Hz   : Hz_Type;
      F_Bus_Hz   : Hz_Type;
      V_Gen_Pu   : Long_Float;
      V_Bus_Pu   : Long_Float;
      Phase_Deg  : Long_Float;   --  generator phase relative to bus
   end record;

   type Sync_Result is record
      Permit_Close : Boolean := False;
      Slip_Hz      : Long_Float := 0.0;
      Phase_Wrap_Deg : Long_Float := 0.0;
      V_Err_Pct    : Long_Float := 0.0;
   end record;

   function Evaluate
     (Cfg : Sync_Config; In_Sig : Sync_Inputs) return Sync_Result;

   --  Wrap a phase angle to (-180, 180].
   function Wrap_180 (Deg : Long_Float) return Long_Float;

end Turbion.Sync;
