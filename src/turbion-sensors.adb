with Ada.Numerics.Generic_Elementary_Functions;

package body Turbion.Sensors is

   package LF_Math is new
     Ada.Numerics.Generic_Elementary_Functions (Long_Float);

   ------------------
   -- Vote_Speed   --
   ------------------

   procedure Vote_Speed
     (Triplex     : in out Speed_Triplex;
      Voted       : out RPM_Type;
      Quorum_Lost : out Boolean)
   is
      A : constant RPM_Type := Triplex.Reading (CH_A);
      B : constant RPM_Type := Triplex.Reading (CH_B);
      C : constant RPM_Type := Triplex.Reading (CH_C);

      function Bad (S : Channel_Status) return Boolean is (not S.Healthy);

      function Disagrees (X, Y : RPM_Type) return Boolean is
        (abs (Long_Float (X) - Long_Float (Y)) > Disagreement_RPM);

      Healthy_Count : Natural := 0;
      Sum           : Long_Float := 0.0;
   begin
      --  Pairwise disagreement: a channel is bad if it disagrees with
      --  *both* of the others.  This is the classic 2oo3 voter.
      if Disagrees (A, B) and Disagrees (A, C) then
         Triplex.Status (CH_A).Healthy := False;
      end if;
      if Disagrees (B, A) and Disagrees (B, C) then
         Triplex.Status (CH_B).Healthy := False;
      end if;
      if Disagrees (C, A) and Disagrees (C, B) then
         Triplex.Status (CH_C).Healthy := False;
      end if;

      for Ch in Channel_Id loop
         if not Bad (Triplex.Status (Ch)) then
            Healthy_Count := Healthy_Count + 1;
            Sum := Sum + Long_Float (Triplex.Reading (Ch));
            Triplex.Status (Ch).Last_Good := Triplex.Reading (Ch);
         end if;
      end loop;

      if Healthy_Count >= 2 then
         Voted := RPM_Type (Sum / Long_Float (Healthy_Count));
         Quorum_Lost := False;
      else
         --  Fall back to the most recent good reading on CH_A.
         Voted := Triplex.Status (CH_A).Last_Good;
         Quorum_Lost := True;
      end if;
   end Vote_Speed;

   -------------------
   -- Pulse_To_RPM  --
   -------------------

   function Pulse_To_RPM
     (Cfg         : Tach_Config;
      Pulse_Ticks : Long_Float) return RPM_Type
   is
      --  Pulses per revolution = teeth count.  Each pulse interval
      --  (in seconds) is Pulse_Ticks / Counter_Hz, so:
      --
      --     rev/s = 1 / (Pulse_Ticks/Counter_Hz * Teeth)
      --     RPM   = rev/s * 60
      Sec_Per_Pulse : constant Long_Float := Pulse_Ticks / Cfg.Counter_Hz;
      Rev_Per_Sec   : constant Long_Float :=
        1.0 / (Sec_Per_Pulse * Long_Float (Cfg.Teeth_Per_Rev));
   begin
      return RPM_Type (Rev_Per_Sec * 60.0);
   end Pulse_To_RPM;

   --------------------------
   -- Vibration_From_Ma    --
   --------------------------

   function Vibration_From_Ma
     (Ma     : Long_Float;
      Lo_Um  : Long_Float := 0.0;
      Hi_Um  : Long_Float := 250.0) return Long_Float
   is
      --  Standard 4-20 mA linearisation.  Out-of-range currents are
      --  clamped (a real DCS would raise a sensor-fault flag instead).
      Span : constant Long_Float := Hi_Um - Lo_Um;
      Norm : Long_Float := (Ma - 4.0) / 16.0;
   begin
      if Norm < 0.0 then Norm := 0.0; end if;
      if Norm > 1.0 then Norm := 1.0; end if;
      return Lo_Um + Norm * Span;
   end Vibration_From_Ma;

   ----------------------
   -- Pt100_To_DegC    --
   ----------------------

   function Pt100_To_DegC (R_Ohms : Long_Float) return DegC_Type is
      --  IEC 60751 coefficients (R0 = 100 ohm).
      R0 : constant := 100.0;
      A  : constant := 3.9083E-3;
      B  : constant := -5.775E-7;
      --  Solve R = R0 (1 + A T + B T^2) for T, positive root:
      --     T = ( -A + sqrt(A^2 - 4 B (1 - R/R0)) ) / (2 B)
      Disc : constant Long_Float := A * A - 4.0 * B * (1.0 - R_Ohms / R0);
      T    : Long_Float;
   begin
      if Disc < 0.0 then
         return 0.0;
      end if;
      T := (-A + LF_Math.Sqrt (Disc)) / (2.0 * B);
      return DegC_Type (T);
   end Pt100_To_DegC;

   ----------------------
   -- Moving average   --
   ----------------------

   procedure MA_Push (F : in out MA_Filter; X : Long_Float) is
   begin
      F.Sum := F.Sum - F.Buf (F.Idx) + X;
      F.Buf (F.Idx) := X;
      if F.Idx = F.Window then
         F.Idx  := 1;
         F.Full := True;
      else
         F.Idx := F.Idx + 1;
      end if;
   end MA_Push;

   function MA_Mean (F : MA_Filter) return Long_Float is
      N : Positive;
   begin
      if F.Full then
         N := F.Window;
      else
         --  Use the number of samples seen so far.  Idx points at the
         --  next slot to fill, so the count is Idx - 1 (samples 1..Idx-1
         --  are valid).  Guard against the empty case.
         if F.Idx = 1 then
            return 0.0;
         end if;
         N := F.Idx - 1;
      end if;
      return F.Sum / Long_Float (N);
   end MA_Mean;

   procedure MA_Reset (F : in out MA_Filter) is
   begin
      F.Sum  := 0.0;
      F.Idx  := 1;
      F.Full := False;
      --  Buf entries are left at their previous values; Sum is what
      --  matters for MA_Mean and is now 0.
   end MA_Reset;

end Turbion.Sensors;
