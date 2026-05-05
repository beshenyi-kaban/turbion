--  Sequence-of-events recorder.
--
--  Fixed-size in-memory ring buffer.  Each record stamps an event with
--  a 1 ms-resolution monotonic timestamp, a tag, and a 32-bit value.
--  The ring is lock-free for a single producer / single consumer; the
--  consumer (Modbus / file flusher) reads from the tail.
--
--  The buffer is sized for ~2 s of events at the worst observed burst
--  rate (a unit trip storms ~250 events).  Older events are dropped.

with Interfaces;    use Interfaces;
with Turbion.Types; use Turbion.Types;

package Turbion.SOE is

   Buffer_Size : constant := 1024;

   type Tag_String is new String (1 .. 16);

   type Event is record
      T_Ms  : Millis     := 0;
      Tag   : Tag_String := (others => ' ');
      Value : Unsigned_32 := 0;
      Seq   : Unsigned_32 := 0;
   end record;

   procedure Record_Event
     (Tag    : String;
      Value  : Unsigned_32;
      Now_Ms : Millis);

   --  Pop one event from the consumer side.  Returns False when empty.
   function Pop (E : out Event) return Boolean;

   function Depth return Natural;

end Turbion.SOE;
