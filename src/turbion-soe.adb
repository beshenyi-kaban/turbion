package body Turbion.SOE is

   type Event_Array is array (Natural range <>) of Event;

   Buf : Event_Array (0 .. Buffer_Size - 1);

   --  Producer writes at Head, consumer reads at Tail.  Both wrap mod
   --  Buffer_Size.  Empty when Head = Tail.
   Head : Natural := 0;
   Tail : Natural := 0;
   Seq  : Unsigned_32 := 0;

   procedure Record_Event
     (Tag    : String;
      Value  : Unsigned_32;
      Now_Ms : Millis)
   is
      E    : Event;
      Last : constant Natural := Natural'Min (Tag'Length, 16);
   begin
      E.T_Ms := Now_Ms;
      E.Tag  := (others => ' ');
      E.Tag (Tag_String'First .. Tag_String'First + Last - 1) :=
        Tag_String (Tag (Tag'First .. Tag'First + Last - 1));
      E.Value := Value;
      Seq := Seq + 1;
      E.Seq := Seq;

      Buf (Head) := E;
      Head := (Head + 1) mod Buffer_Size;

      --  Overrun: if head catches up to tail, drop oldest by advancing
      --  tail.  Comment-of-record: "the consumer is slow; we MUST keep
      --  the most recent events in preference to the oldest".
      if Head = Tail then
         Tail := (Tail + 1) mod Buffer_Size;
      end if;
   end Record_Event;

   function Pop (E : out Event) return Boolean is
   begin
      if Tail = Head then
         return False;
      end if;
      E := Buf (Tail);
      Tail := (Tail + 1) mod Buffer_Size;
      return True;
   end Pop;

   function Depth return Natural is
   begin
      if Head >= Tail then
         return Head - Tail;
      else
         return Buffer_Size - (Tail - Head);
      end if;
   end Depth;

end Turbion.SOE;
