--  Speed-load (droop) characteristic.
--
--  In a synchronous machine in parallel, the governor follows a
--  proportional speed-load line:
--
--     f      = f_ref - R * (P - P_ref) / P_base
--
--  R is the droop in p.u. (4 % is typical for utility steam units).
--  Internally we work in Hz at the public boundary and in p.u. inside.

with Turbion.Types; use Turbion.Types;

package Turbion.Droop is

   type Droop_Config is record
      R          : Long_Float := 0.04;     --  4 % droop, dimensionless
      F_Base_Hz  : Hz_Type    := 60.0;
      P_Base_MW  : MW_Type    := 600.0;    --  rated electrical output
   end record;

   --  Given a measured generator load (P_Gen, MW) and a reference
   --  load set-point (P_Ref, MW), return the speed setpoint to send
   --  to the inner PID.  Frequency reference is f_ref (typically the
   --  grid nominal, 50 or 60 Hz).
   function Speed_Setpoint
     (Cfg     : Droop_Config;
      F_Ref   : Hz_Type;
      P_Gen   : MW_Type;
      P_Ref   : MW_Type) return RPM_Type;

   --  Convert MW to per-unit on the machine base.
   function To_PU (Cfg : Droop_Config; P : MW_Type) return Long_Float
     is (Long_Float (P) / Long_Float (Cfg.P_Base_MW));

   --  Hz <-> RPM for a 2-pole machine (synchronous speed = 60 * f).
   --  Multi-pole machines must scale externally.
   function Hz_To_RPM (F : Hz_Type) return RPM_Type
     is (RPM_Type (Long_Float (F) * 60.0));

end Turbion.Droop;
