package body Turbion.Droop is

   function Speed_Setpoint
     (Cfg     : Droop_Config;
      F_Ref   : Hz_Type;
      P_Gen   : MW_Type;
      P_Ref   : MW_Type) return RPM_Type
   is
      --  Per-unit deviation between actual and reference load.
      DPU : constant Long_Float := To_PU (Cfg, P_Gen) - To_PU (Cfg, P_Ref);
      F   : constant Long_Float :=
        Long_Float (F_Ref) - Cfg.R * DPU * Long_Float (Cfg.F_Base_Hz);
   begin
      return Hz_To_RPM (Hz_Type (F));
   end Speed_Setpoint;

end Turbion.Droop;
