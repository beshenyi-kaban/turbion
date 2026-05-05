package body Turbion.Valves is

   procedure Step
     (Cfg          : Valve_Config;
      St           : in out Valve_State;
      New_Demand   : Percent_Type;
      Measured_Pos : Percent_Type;
      Dt_S         : Long_Float)
   is
      --  Slew-rate limit: max change of New_Demand from previous demand
      --  per cycle is Slew_Pct_S * Dt_S.
      Max_Step : constant Long_Float := Cfg.Slew_Pct_S * Dt_S;
      Want     : Long_Float := Long_Float (New_Demand);
      Prev     : constant Long_Float := Long_Float (St.Demand);
      Delta_Cmd : Long_Float;
      Err      : Long_Float;
   begin
      --  Slew limiter.
      if Want - Prev > Max_Step then
         Want := Prev + Max_Step;
      elsif Prev - Want > Max_Step then
         Want := Prev - Max_Step;
      end if;

      --  Travel limit.
      if Want > Long_Float (Cfg.Pos_Max) then
         Want := Long_Float (Cfg.Pos_Max);
         St.Saturated := True;
      elsif Want < Long_Float (Cfg.Pos_Min) then
         Want := Long_Float (Cfg.Pos_Min);
         St.Saturated := True;
      else
         St.Saturated := False;
      end if;

      St.Demand := Percent_Type (Want);

      --  Servo drive: proportional to position error, with deadband.
      Err := Want - Long_Float (Measured_Pos);
      if abs Err < Cfg.Deadband_Pct then
         Err := 0.0;
      end if;
      Delta_Cmd := Err;
      St.Drive_Ma := Cfg.Coil_Gain * Delta_Cmd;

      --  Stuck detection: position has not moved while drive is non-zero.
      if abs (Long_Float (Measured_Pos) - Long_Float (St.Position)) < 0.05
        and then abs St.Drive_Ma > 0.5
      then
         St.Stuck_Ms := St.Stuck_Ms + Millis (Dt_S * 1000.0);
      else
         St.Stuck_Ms := 0;
      end if;

      St.Position := Measured_Pos;
   end Step;

   procedure Trip_Closed (St : in out Valve_State) is
   begin
      St.Demand    := 0.0;
      St.Drive_Ma  := -100.0;   --  full close coil
      St.Saturated := True;
   end Trip_Closed;

end Turbion.Valves;
