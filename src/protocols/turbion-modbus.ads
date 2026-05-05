--  Modbus TCP server (function codes 3, 4, 6, 16) for HMI / DCS access
--  to live process variables and selected set-points.
--
--  The register map is published in docs/REGISTER_MAP.txt; the parser
--  below is intentionally minimal -- the full unit-id range is honoured
--  but coil access (FC 1, 5, 15) is not implemented because the unit
--  has no boolean DCS interface (everything is read via holding regs).
--
--  Authentication: Modbus has no native auth.  A 4-byte HMAC of the
--  client IP || function-code || data is appended after the standard
--  PDU when Cfg.Authenticate = True.  The shared key is loaded from
--  the secure parameter store at boot.

with Interfaces;          use Interfaces;
with Turbion.Types;       use Turbion.Types;

package Turbion.Modbus is

   type Byte_Array is array (Natural range <>) of Unsigned_8;

   type Server_Config is record
      Unit_Id      : Unsigned_8 := 1;
      Authenticate : Boolean    := False;
      HMAC_Key     : Byte_Array (0 .. 15) := (others => 0);
   end record;

   --  Decode one MBAP+PDU frame and produce the response in Resp.
   --  Returns the number of bytes written to Resp.  Returns 0 on
   --  malformed frames.
   function Handle_Frame
     (Cfg     : Server_Config;
      Req     : Byte_Array;
      Resp    : in out Byte_Array) return Natural;

   --  Hook called by the application to update a holding register.
   --  Index is the register number (0-based), per REGISTER_MAP.txt.
   procedure Write_Reg (Index : Natural; Value : Unsigned_16);
   function  Read_Reg  (Index : Natural) return Unsigned_16;

end Turbion.Modbus;
