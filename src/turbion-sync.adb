package body Turbion.Sync is

   function Wrap_180 (Deg : Long_Float) return Long_Float is
      X : Long_Float := Deg;
   begin
      --  Normalise into (-360, 360) cheaply, then fold.
      while X > 180.0 loop
         X := X - 360.0;
      end loop;
      while X < -180.0 loop
         X := X + 360.0;
      end loop;
      return X;
   end Wrap_180;

   function Evaluate
     (Cfg : Sync_Config; In_Sig : Sync_Inputs) return Sync_Result
   is
      R : Sync_Result;
      Phase_Adv : Long_Float;
   begin
      R.Slip_Hz       := Long_Float (In_Sig.F_Gen_Hz) - Long_Float (In_Sig.F_Bus_Hz);
      R.V_Err_Pct     := (In_Sig.V_Gen_Pu - In_Sig.V_Bus_Pu) * 100.0;

      --  Lead the breaker close by Slip * Delay (the rotor advances
      --  Slip Hz * 360 deg/s during the breaker close mechanism delay).
      Phase_Adv := R.Slip_Hz * 360.0 * Cfg.Breaker_Delay_Ms / 1000.0;
      R.Phase_Wrap_Deg := Wrap_180 (In_Sig.Phase_Deg + Phase_Adv);

      R.Permit_Close :=
        abs R.Slip_Hz       < Cfg.Slip_Hz_Max
        and then R.Slip_Hz  > 0.0       --  positive slip only
        and then abs R.V_Err_Pct < Cfg.V_Err_Pct_Max
        and then abs R.Phase_Wrap_Deg < Cfg.Phase_Deg_Max;

      return R;
   end Evaluate;

end Turbion.Sync;
