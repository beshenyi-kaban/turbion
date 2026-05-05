with Ada.Text_IO; use Ada.Text_IO;
with Turbion.Types;     use Turbion.Types;
with Turbion.Sensors;   use Turbion.Sensors;
with Turbion.PID;
with Turbion.Sync;
with Turbion.Overspeed;
with Turbion.Governor;

procedure Test_Main is
   Pass : Natural := 0;
   Fail : Natural := 0;

   procedure Check (Cond : Boolean; Tag : String) is
   begin
      if Cond then
         Pass := Pass + 1;
      else
         Fail := Fail + 1;
         Put_Line ("FAIL: " & Tag);
      end if;
   end Check;

   procedure Test_Voting is
      T : Speed_Triplex;
      V : RPM_Type;
      Q : Boolean;
   begin
      T.Reading := (3600.0, 3601.0, 3599.0);
      Vote_Speed (T, V, Q);
      Check (not Q, "voting: nominal quorum holds");
      Check (abs (Long_Float (V) - 3600.0) < 1.0, "voting: median ~3600");

      --  One channel deviates wildly.
      T.Reading := (3600.0, 3600.0, 4100.0);
      T.Status  := (others => (others => <>));
      Vote_Speed (T, V, Q);
      Check (not T.Status (CH_C).Healthy, "voting: bad channel marked");
   end Test_Voting;

   procedure Test_Pid_Step is
      use Turbion.PID;
      C : Controller;
   begin
      Initialise
        (C,
         Gains  => (Kp => 1.0, Ti => 1.0, Td => 0.0, N => 10.0),
         L      => (U_Min => -10.0, U_Max => 10.0),
         Dt_S   => 0.01);
      declare
         U : Long_Float;
      begin
         Step (C, SP => 1.0, PV => 0.0, U => U);
         Check (U > 0.0, "pid: positive error -> positive output");
      end;
   end Test_Pid_Step;

   procedure Test_Sync is
      use Turbion.Sync;
      Cfg : constant Sync_Config := (others => <>);
      In_S : Sync_Inputs :=
        (F_Gen_Hz => 60.02, F_Bus_Hz => 60.0,
         V_Gen_Pu => 1.0, V_Bus_Pu => 1.0, Phase_Deg => 2.0);
      R    : Sync_Result;
   begin
      R := Evaluate (Cfg, In_S);
      Check (R.Permit_Close, "sync: small positive slip permits close");
   end Test_Sync;

   procedure Test_Overspeed is
      use Turbion.Overspeed;
      Cfg : constant OST_Config :=
        (Rated_RPM => 3600.0, Trip_Pct => 110.0, Reset_Pct => 95.0);
      St  : OST_State;
      T   : Speed_Triplex;
   begin
      T.Reading := (4000.0, 4000.0, 3650.0);
      Step (Cfg, T, St, Now_Ms => 1000);
      Check (St.Tripped, "ost: 2oo3 above 110% trips");
   end Test_Overspeed;

begin
   Put_Line ("turbion test suite");
   Test_Voting;
   Test_Pid_Step;
   Test_Sync;
   Test_Overspeed;
   Put_Line ("PASS=" & Pass'Image & "  FAIL=" & Fail'Image);
end Test_Main;
