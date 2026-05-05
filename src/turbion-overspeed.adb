package body Turbion.Overspeed is

   procedure Set_Reason (St : in out OST_State; Msg : String) is
      Last : constant Natural :=
        Natural'Min (Msg'Length, St.Reason'Length);
   begin
      St.Reason := (others => ' ');
      St.Reason (1 .. Last) := Msg (Msg'First .. Msg'First + Last - 1);
   end Set_Reason;

   procedure Step
     (Cfg     : OST_Config;
      Triplex : in out Speed_Triplex;
      St      : in out OST_State;
      Now_Ms  : Millis)
   is
      Trip_RPM  : constant Long_Float :=
        Long_Float (Cfg.Rated_RPM) * Cfg.Trip_Pct / 100.0;
      Reset_RPM : constant Long_Float :=
        Long_Float (Cfg.Rated_RPM) * Cfg.Reset_Pct / 100.0;

      Voted    : RPM_Type;
      Lost     : Boolean;
      Over     : Natural := 0;
   begin
      Vote_Speed (Triplex, Voted, Lost);

      --  2oo3 overspeed: trip if at least two channels read above the
      --  threshold, regardless of voter health (defence in depth -- a
      --  faulted channel reading high must still trip).
      for Ch in Channel_Id loop
         if Long_Float (Triplex.Reading (Ch)) > Trip_RPM then
            Over := Over + 1;
         end if;
      end loop;

      if Over >= 2 and not St.Tripped then
         St.Tripped     := True;
         St.Acked       := False;
         St.Last_Trip_Ms := Now_Ms;
         Set_Reason (St, "ELECTRICAL OVERSPEED 2oo3");
      end if;

      --  Quorum loss is itself a trip (we can no longer protect).
      if Lost and not St.Tripped then
         St.Tripped     := True;
         St.Last_Trip_Ms := Now_Ms;
         Set_Reason (St, "SPEED CHANNEL QUORUM LOST");
      end if;

      --  Latch reset: only when speed below Reset_Pct AND ack received.
      if St.Tripped and St.Acked
        and then Long_Float (Voted) < Reset_RPM
      then
         St.Tripped := False;
         St.Acked   := False;
         Set_Reason (St, "");
      end if;
   end Step;

   procedure Acknowledge (St : in out OST_State) is
   begin
      St.Acked := True;
   end Acknowledge;

end Turbion.Overspeed;
