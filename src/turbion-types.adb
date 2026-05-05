package body Turbion.Types is

   Q15_Scale : constant Long_Float := 32768.0;
   Q31_Scale : constant Long_Float := 2147483648.0;

   ----------------
   -- Conversion --
   ----------------

   function To_Q15 (X : Long_Float) return Q15 is
      Y : Long_Float := X * Q15_Scale;
   begin
      if Y >= Long_Float (Integer_16'Last) then
         return Q15 (Integer_16'Last);
      elsif Y <= Long_Float (Integer_16'First) then
         return Q15 (Integer_16'First);
      end if;
      return Q15 (Integer_16 (Y));
   end To_Q15;

   function To_Q31 (X : Long_Float) return Q31 is
      Y : Long_Float := X * Q31_Scale;
   begin
      if Y >= Long_Float (Integer_32'Last) then
         return Q31 (Integer_32'Last);
      elsif Y <= Long_Float (Integer_32'First) then
         return Q31 (Integer_32'First);
      end if;
      return Q31 (Integer_32 (Y));
   end To_Q31;

   function From_Q15 (X : Q15) return Long_Float is
     (Long_Float (Integer_16 (X)) / Q15_Scale);

   function From_Q31 (X : Q31) return Long_Float is
     (Long_Float (Integer_32 (X)) / Q31_Scale);

   ----------------------
   -- Saturating ops   --
   ----------------------

   function Sat_Add (A, B : Q15) return Q15 is
      S : constant Integer_32 := Integer_32 (A) + Integer_32 (B);
   begin
      if S > Integer_32 (Integer_16'Last) then
         return Q15 (Integer_16'Last);
      elsif S < Integer_32 (Integer_16'First) then
         return Q15 (Integer_16'First);
      end if;
      return Q15 (Integer_16 (S));
   end Sat_Add;

   function Sat_Sub (A, B : Q15) return Q15 is
   begin
      return Sat_Add (A, Q15 (-Integer_16 (B)));
   end Sat_Sub;

   function Sat_Add (A, B : Q31) return Q31 is
      --  Widen via Integer_64 to avoid overflow on the intermediate sum.
      S : constant Integer_64 := Integer_64 (A) + Integer_64 (B);
   begin
      if S > Integer_64 (Integer_32'Last) then
         return Q31 (Integer_32'Last);
      elsif S < Integer_64 (Integer_32'First) then
         return Q31 (Integer_32'First);
      end if;
      return Q31 (Integer_32 (S));
   end Sat_Add;

   function Sat_Mul (A, B : Q15) return Q15 is
      --  (a * b) >> 15.   Widening to 32 bits is sufficient because
      --  |a|, |b| < 2**15 so the product fits in 30 bits.
      P : constant Integer_32 :=
        Integer_32 (A) * Integer_32 (B) / 2 ** 15;
   begin
      if P > Integer_32 (Integer_16'Last) then
         return Q15 (Integer_16'Last);
      elsif P < Integer_32 (Integer_16'First) then
         return Q15 (Integer_16'First);
      end if;
      return Q15 (Integer_16 (P));
   end Sat_Mul;

   function Sat_Mul (A, B : Q31) return Q31 is
      P : constant Integer_64 :=
        Integer_64 (A) * Integer_64 (B) / 2 ** 31;
   begin
      if P > Integer_64 (Integer_32'Last) then
         return Q31 (Integer_32'Last);
      elsif P < Integer_64 (Integer_32'First) then
         return Q31 (Integer_32'First);
      end if;
      return Q31 (Integer_32 (P));
   end Sat_Mul;

end Turbion.Types;
