package body Turbion.Sequencer is

   procedure Enter (St : in out Sequencer_State; M : Mode; Now : Millis) is
   begin
      St.Phase          := M;
      St.Phase_Entry_Ms := Now;
   end Enter;

   procedure Step
     (St      : in out Sequencer_State;
      Speed   : RPM_Type;
      G       : in out Governor;
      Now_Ms  : Millis;
      Bands   : Critical_Bands := Default_Critical)
   is
      Dwell : constant Millis := Now_Ms - St.Phase_Entry_Ms;
   begin
      case St.Phase is
         when Off =>
            --  Latched off: only an explicit Request_Mode can leave.
            null;

         when Turning_Gear =>
            --  Lube established at any speed > 0.  After 30 s on TG
            --  the operator may request Rolling.
            if Dwell > 30_000 then
               Request_Mode (G, Turning_Gear);
            end if;

         when Rolling =>
            --  Track critical-speed bands.  Entry is the first cycle
            --  the speed crosses Lo_RPM upwards; exit is the cycle
            --  it crosses Hi_RPM upwards.  Accelerate hard between.
            for I in Bands'Range loop
               if Long_Float (Speed) >= Long_Float (Bands (I).Lo_RPM)
                 and Long_Float (Speed) <  Long_Float (Bands (I).Hi_RPM)
               then
                  if not St.In_Critical then
                     St.In_Critical       := True;
                     St.Critical_Idx      := I;
                     St.Critical_Entry_Ms := Now_Ms;
                  end if;
               end if;
            end loop;

            if St.In_Critical
              and then Long_Float (Speed)
                       >= Long_Float (Bands (St.Critical_Idx).Hi_RPM)
            then
               --  We expect to have spent < Min_Pass_Ms in the band.
               if Now_Ms - St.Critical_Entry_Ms
                 > Bands (St.Critical_Idx).Min_Pass_Ms
               then
                  --  Dwelt too long in critical; trip and abort.
                  Request_Mode (G, Tripped);
               end if;
               St.In_Critical := False;
            end if;

            --  Reached rated speed -> hand off to synchroniser.
            if Long_Float (Speed) > 3590.0 then
               Enter (St, Synchronising, Now_Ms);
            end if;

         when Synchronising =>
            --  Closing the breaker is the synchroniser's job; here we
            --  just wait for the operator to confirm grid parallel.
            null;

         when On_Line =>
            null;

         when Tripped =>
            null;
      end case;
   end Step;

end Turbion.Sequencer;
