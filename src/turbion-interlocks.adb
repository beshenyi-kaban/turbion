package body Turbion.Interlocks is

   procedure Update
     (L            : in out Latch;
      Active       : Cause_Set;
      Now_Ms       : Millis;
      Reset_Press  : Boolean)
   is
      Any_Active : Boolean := False;
   begin
      L.Causes := Active;

      for C in Cause loop
         if C /= None and then Active (C) then
            Any_Active := True;
            if not L.Tripped then
               L.Tripped      := True;
               L.First_Out    := C;
               L.First_Out_Ms := Now_Ms;
            end if;
         end if;
      end loop;

      --  Reset is honoured only when no cause is currently asserted;
      --  this prevents an operator from clearing a live trip.
      if Reset_Press and not Any_Active then
         L.Tripped     := False;
         L.First_Out   := None;
      end if;
   end Update;

end Turbion.Interlocks;
