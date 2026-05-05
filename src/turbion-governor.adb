with Turbion.SOE;

package body Turbion.Governor is

   --  Default tuning -- conservative and safe; site engineers retune
   --  before commissioning.  Kp/Ti chosen for a 600 MW reheat unit.
   Default_PID : constant Turbion.PID.Gains :=
     (Kp => 4.0, Ti => 0.8, Td => 0.05, N => 10.0);
   Default_Lim : constant Turbion.PID.Limits :=
     (U_Min => 0.0, U_Max => 100.0);
   Default_MSV : constant Turbion.Valves.Valve_Config :=
     (Pos_Min => 0.0, Pos_Max => 100.0,
      Slew_Pct_S => 200.0, Deadband_Pct => 0.5,
      Coil_Gain => 4.0, Stuck_Limit_Ms => 500);

   procedure Initialise (G : out Governor) is
   begin
      G.M := Off;
      Turbion.PID.Initialise
        (G.Speed_PID, Default_PID, Default_Lim,
         Dt_S => Long_Float (Fast_Cycle_Ms) / 1000.0);
      G.MSV     := (others => <>);
      G.MSV_Cfg := Default_MSV;
      G.OST_Cfg := (Rated_RPM => 3600.0, Trip_Pct => 110.0, Reset_Pct => 95.0);
      G.OST     := (others => <>);
      G.Trip_Latch := (others => <>);
      G.Load_SP_MW := 0.0;
      G.Speed_SP_RPM := 0.0;
   end Initialise;

   procedure Request_Mode (G : in out Governor; M : Mode) is
   begin
      G.M := M;
   end Request_Mode;

   procedure Set_Load_Setpoint (G : in out Governor; P_MW : MW_Type) is
   begin
      G.Load_SP_MW := P_MW;
   end Set_Load_Setpoint;

   procedure Step
     (G    : in out Governor;
      In_F : in out Frame;
      Out_F : out Output)
   is
      Speed_PV  : RPM_Type;
      Quorum_Lost : Boolean;
      U_Speed   : Long_Float;
      Causes    : Turbion.Interlocks.Cause_Set;
   begin
      --  1. Vote speed channels.
      Vote_Speed (In_F.Triplex, Speed_PV, Quorum_Lost);

      --  2. Step the OST first so a runaway trips before we touch the
      --     valve.  This must complete before the PID write.
      Turbion.Overspeed.Step
        (G.OST_Cfg, In_F.Triplex, G.OST, In_F.Now_Ms);

      --  3. Build the interlock cause vector.
      Causes (Turbion.Interlocks.Overspeed)        := G.OST.Tripped;
      Causes (Turbion.Interlocks.Quorum_Lost)      := Quorum_Lost;
      Causes (Turbion.Interlocks.Low_Vacuum)       :=
        Long_Float (In_F.Vac_Bar) > -0.85;     --  -0.85 barg = high pressure
      Causes (Turbion.Interlocks.High_Vibration)   := In_F.Vib_Um > 150.0;
      Causes (Turbion.Interlocks.Low_Oil_Press)    :=
        Long_Float (In_F.Oil_Bar) < 1.4;
      Causes (Turbion.Interlocks.High_Bearing_Temp) :=
        Long_Float (In_F.Brg_T) > 110.0;

      Turbion.Interlocks.Update
        (G.Trip_Latch, Causes, In_F.Now_Ms, In_F.Reset_Press);

      --  4. Compute speed setpoint via droop characteristic.
      G.Speed_SP_RPM := Turbion.Droop.Speed_Setpoint
        (G.Droop_Cfg, In_F.F_Bus_Hz, In_F.P_Gen_MW, G.Load_SP_MW);

      --  5. Speed PID -> valve demand.  Skip the controller entirely
      --     when tripped; a tripped unit must drive the MSV closed.
      if G.Trip_Latch.Tripped then
         Turbion.Valves.Trip_Closed (G.MSV);
         Out_F.MSV_Demand := 0.0;
         Out_F.Mode_Out := Tripped;
         Out_F.Tripped  := True;
         Turbion.SOE.Record_Event ("TRIP", 1, In_F.Now_Ms);
         return;
      end if;

      Turbion.PID.Step
        (G.Speed_PID,
         SP => Long_Float (G.Speed_SP_RPM),
         PV => Long_Float (Speed_PV),
         U  => U_Speed);

      --  6. Drive the main steam valve with the PID output.
      Turbion.Valves.Step
        (G.MSV_Cfg, G.MSV,
         Percent_Type (U_Speed),
         In_F.MSV_Pos,
         Long_Float (Fast_Cycle_Ms) / 1000.0);

      Out_F.MSV_Demand := G.MSV.Demand;
      Out_F.Mode_Out   := G.M;
      Out_F.Tripped    := False;
   end Step;

end Turbion.Governor;
