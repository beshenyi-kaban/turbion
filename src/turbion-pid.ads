--  Discrete PID with anti-windup back-calculation and a first-order
--  derivative filter.  The implementation uses the "ideal" form
--
--     u(t) = Kp * ( e + (1/Ti) * Integral(e dt) + Td * de/dt )
--
--  with derivative-on-PV (NOT on error) to avoid set-point kicks, and
--  output saturation between U_Min..U_Max.  When the output saturates,
--  the integral state is bled back through Kt = 1/Ti so the controller
--  recovers smoothly once the actuator comes off the rail.

with Turbion.Types; use Turbion.Types;

package Turbion.PID is

   type Gains is record
      Kp : Long_Float := 1.0;
      Ti : Long_Float := 1.0;   --  integral time, seconds
      Td : Long_Float := 0.0;   --  derivative time, seconds
      N  : Long_Float := 10.0;  --  derivative filter coefficient
   end record;

   type Limits is record
      U_Min : Long_Float := -100.0;
      U_Max : Long_Float :=  100.0;
   end record;

   type Controller is private;

   procedure Initialise
     (C        : out Controller;
      G        : Gains;
      L        : Limits;
      Dt_S     : Long_Float);

   --  Step the controller.  SP and PV are in user units; the returned
   --  output is in user units, already saturated to L.U_Min..L.U_Max.
   procedure Step
     (C  : in out Controller;
      SP : Long_Float;
      PV : Long_Float;
      U  : out Long_Float);

   --  Reset integrator + derivative state.  The output is forced to
   --  Bumpless_U on the next call to Step (use when transferring from
   --  manual to auto: pass the current actuator position).
   procedure Reset (C : in out Controller; Bumpless_U : Long_Float := 0.0);

   --  Manual override.  While Manual is True the controller passes
   --  Manual_U straight through and freezes the integrator.
   procedure Set_Manual
     (C        : in out Controller;
      Manual   : Boolean;
      Manual_U : Long_Float := 0.0);

private

   type Controller is record
      G          : Gains;
      L          : Limits;
      Dt         : Long_Float := 0.01;
      Integ      : Long_Float := 0.0;
      Prev_PV    : Long_Float := 0.0;
      D_Filt     : Long_Float := 0.0;
      Manual     : Boolean    := False;
      Manual_U   : Long_Float := 0.0;
      First_Step : Boolean    := True;
   end record;

end Turbion.PID;
