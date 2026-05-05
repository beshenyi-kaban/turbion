package body Turbion.PID is

   procedure Initialise
     (C        : out Controller;
      G        : Gains;
      L        : Limits;
      Dt_S     : Long_Float)
   is
   begin
      C.G  := G;
      C.L  := L;
      C.Dt := Dt_S;
      C.Integ := 0.0;
      C.Prev_PV := 0.0;
      C.D_Filt  := 0.0;
      C.Manual  := False;
      C.Manual_U := 0.0;
      C.First_Step := True;
   end Initialise;

   procedure Reset (C : in out Controller; Bumpless_U : Long_Float := 0.0) is
   begin
      --  Pre-load the integrator so that the first Step() call returns
      --  Bumpless_U exactly when SP = PV.
      C.Integ      := Bumpless_U;
      C.D_Filt     := 0.0;
      C.First_Step := True;
   end Reset;

   procedure Set_Manual
     (C        : in out Controller;
      Manual   : Boolean;
      Manual_U : Long_Float := 0.0)
   is
   begin
      C.Manual   := Manual;
      C.Manual_U := Manual_U;
   end Set_Manual;

   procedure Step
     (C  : in out Controller;
      SP : Long_Float;
      PV : Long_Float;
      U  : out Long_Float)
   is
      Err   : constant Long_Float := SP - PV;
      P_Out : Long_Float;
      I_Out : Long_Float;
      D_Out : Long_Float := 0.0;
      U_Raw : Long_Float;
      U_Sat : Long_Float;
      Alpha : Long_Float;
   begin
      if C.Manual then
         C.Integ := C.Manual_U;
         U := C.Manual_U;
         C.Prev_PV := PV;
         return;
      end if;

      --  Proportional.
      P_Out := C.G.Kp * Err;

      --  Integral term.  Trapezoidal accumulation.
      if C.G.Ti > 0.0 then
         C.Integ := C.Integ + (C.G.Kp / C.G.Ti) * Err * C.Dt;
      end if;
      I_Out := C.Integ;

      --  Derivative term -- on PV, with first-order filter:
      --
      --     d_filt += (Td/N) * (dPV/dt - d_filt) * dt / Td
      --
      --  which simplifies to a 1-pole IIR with alpha = N*dt/(Td + N*dt).
      if C.G.Td > 0.0 and not C.First_Step then
         declare
            DPV : constant Long_Float := (PV - C.Prev_PV) / C.Dt;
         begin
            Alpha := (C.G.N * C.Dt) / (C.G.Td + C.G.N * C.Dt);
            C.D_Filt := C.D_Filt + Alpha * (DPV - C.D_Filt);
            D_Out := -C.G.Kp * C.G.Td * C.D_Filt;
         end;
      end if;

      U_Raw := P_Out + I_Out + D_Out;

      --  Saturate.
      if U_Raw > C.L.U_Max then
         U_Sat := C.L.U_Max;
      elsif U_Raw < C.L.U_Min then
         U_Sat := C.L.U_Min;
      else
         U_Sat := U_Raw;
      end if;

      --  Anti-windup: bleed integrator by Kt * (U_Sat - U_Raw) per step.
      --  Kt = 1/Ti is the standard tracking constant.
      if C.G.Ti > 0.0 then
         C.Integ := C.Integ + (U_Sat - U_Raw) / C.G.Ti * C.Dt;
      end if;

      C.Prev_PV    := PV;
      C.First_Step := False;
      U            := U_Sat;
   end Step;

end Turbion.PID;
