--  Numeric types and unit conversions shared across the library.
--
--  Q15 / Q31 fixed-point types are used in the inner control loops to
--  guarantee deterministic timing on targets without an FPU.  IEEE-754
--  Long_Float is used at boundaries (set-points, telemetry) and in
--  configuration helpers.
--
--  Saturating arithmetic is provided through Sat_Add / Sat_Mul.  All
--  fixed-point multiplications inside the library MUST go through
--  Sat_Mul; bare "*" on Q15/Q31 is a latent overflow waiting to happen.

with Interfaces; use Interfaces;

package Turbion.Types is

   --  ------------------------------------------------------------------
   --  Engineering units
   --  ------------------------------------------------------------------

   type RPM_Type   is new Long_Float range 0.0 .. 6000.0;
   type Rad_S_Type is new Long_Float;
   type Hz_Type    is new Long_Float range 0.0 .. 100.0;
   type MW_Type    is new Long_Float range -50.0 .. 1500.0;
   type Bar_Type   is new Long_Float range -1.0 .. 350.0;
   type Pa_Type    is new Long_Float;
   type DegC_Type  is new Long_Float range -50.0 .. 700.0;
   type Kelvin_Type is new Long_Float range 0.0 .. 1500.0;
   type Percent_Type is new Long_Float range -10.0 .. 110.0;

   Pi : constant := 3.14159265358979323846;

   --  RPM <-> rad/s.  RPM = rev/min, so omega = 2*pi*RPM/60.
   function To_Rad_S (R : RPM_Type) return Rad_S_Type
     is (Rad_S_Type (Long_Float (R) * 2.0 * Pi / 60.0));

   --  Inverse of the above.  Note we deliberately divide by 2*pi (not
   --  multiply by 60 / (2*pi)) so the FPU rounding matches To_Rad_S.
   function To_RPM (W : Rad_S_Type) return RPM_Type
     is (RPM_Type (Long_Float (W) * 60.0 / (Pi * 2.0)));

   function To_Kelvin (T : DegC_Type) return Kelvin_Type
     is (Kelvin_Type (Long_Float (T) + 273.15));

   --  Bar(g) -> Pa(absolute).  Standard atmosphere = 1.01325 bar.
   function Bar_G_To_Pa_Abs (B : Bar_Type) return Pa_Type
     is (Pa_Type ((Long_Float (B) + 1.01325) * 100_000.0));

   --  ------------------------------------------------------------------
   --  Q15 / Q31 fixed-point
   --  ------------------------------------------------------------------

   --  Q15: 1 sign + 15 fractional bits.  Range [-1.0, 1.0).
   type Q15 is new Integer_16;
   Q15_One  : constant Q15 := Q15 (Integer_16'Last);   --  ~ +0.99997
   Q15_Zero : constant Q15 := 0;

   --  Q31: 1 sign + 31 fractional bits.  Range [-1.0, 1.0).
   type Q31 is new Integer_32;
   Q31_One  : constant Q31 := Q31 (Integer_32'Last);
   Q31_Zero : constant Q31 := 0;

   function To_Q15 (X : Long_Float) return Q15;
   function To_Q31 (X : Long_Float) return Q31;
   function From_Q15 (X : Q15) return Long_Float;
   function From_Q31 (X : Q31) return Long_Float;

   --  Saturating add/sub.  Used by the integrators to clamp at +/-1.0.
   function Sat_Add (A, B : Q15) return Q15;
   function Sat_Sub (A, B : Q15) return Q15;
   function Sat_Add (A, B : Q31) return Q31;

   --  Saturating multiply.  Internally widens to 32/64 bits, shifts
   --  right by the fractional width, then clamps.
   function Sat_Mul (A, B : Q15) return Q15;
   function Sat_Mul (A, B : Q31) return Q31;

   --  ------------------------------------------------------------------
   --  Time
   --  ------------------------------------------------------------------

   --  Monotonic millisecond counter.  Wraps every ~49.7 days; callers
   --  that need to compare timestamps across that boundary should use
   --  Elapsed_Ms which performs unsigned subtraction.
   subtype Millis is Unsigned_32;

   function Elapsed_Ms (Now, Then_Ms : Millis) return Millis
     is (Now - Then_Ms);

end Turbion.Types;
