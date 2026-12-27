open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Annotations_media_fragment_cases

let found ?end_ ?region start = Some { start; end_; region }
let rectangle unit (x, y, width, height) = { unit; x; y; width; height }
let pixels = rectangle Pixel
let percent = rectangle Percent
let read why fragment found : read_item = { why; fragment; found }

let written why start end_ fragment : written_item =
  { why; start; end_; fragment }

let v =
  Author.table "annotations" "media-fragment-cases" ~stamp
    {
      comment =
        "The part of a recording a FragmentSelector's value finds, as every \
         implementation that reads one must read it, and the value one writes \
         of a span of a recording (W3C-SELECTORS.md, \"Audio and video \
         selectors\"). The value is a fragment as Media Fragments URI 1.0 \
         (basic) has one, without its `#`. Each implementation runs every case \
         of the array whose direction it implements, and fails on a \
         difference. READ finds in `fragment` what `found` states: from \
         `start`, in seconds from the recording's beginning, up to `end` and \
         not at it, and `region`, the rectangle of the picture, or null for \
         all of it. `end` is null where the value states none: the part then \
         ends where the recording does, which a value does not say and a \
         reader that draws the part has to know. `found` is null where the \
         value finds nothing. The value is split at each `&`, and each piece \
         at its first `=` into a name and a value, and only then, in both, is \
         each `%` with the two hexadecimal digits after it replaced, once, by \
         the byte they stand for. A piece with a `%` that has no two after it, \
         or whose bytes are then no UTF-8, counts for nothing. A `+` is a \
         plus. Two names are read, each exactly as it is here: `t` and `xywh`. \
         A piece of any other name counts for nothing (`T`, `track`, `id`), \
         and so does one whose value is not what its name takes. Of several \
         that are, the last counts, where a PDF's value has the first \
         (pdf_fragment_cases.ml). A `t` is a start; a start, a comma and an \
         end; or a comma and an end, whose start is 0; with `npt:` before all \
         of it or not. A time is seconds, one digit or more; or minutes and \
         seconds, `mm:ss`; or hours, minutes and seconds, `h:mm:ss`, the hours \
         one digit or more; the minutes and the seconds of the last two are \
         two digits each, `00` to `59`. After the seconds of any come, or do \
         not, a point and digits, or a point alone. The two times need not be \
         in one form. The digits are `0` to `9` alone, and nothing else is in \
         a time: no sign, no exponent, no white space. A time too large to \
         read as a finite double is none. A `t` whose start is not before its \
         end is none, so a moment is no part. A time in SMPTE's form or a \
         clock's is none either: only the advanced specification has them. An \
         `xywh` is `x`, `y`, a width and a height, four whole numbers with \
         commas between, with `pixel:` or `percent:` before them or neither, \
         which is `pixel:`. Each is digits alone and at most 9007199254740991. \
         The width and the height are above 0. In percent, `x` and the width \
         come to 100 at most, and so do `y` and the height. An `xywh` with no \
         `t` is that rectangle for the whole recording. What is past the \
         recording's end or outside its picture is for the reader that draws \
         it, which knows both, and is in no case here. WRITTEN is the value \
         written of a span from `start` to `end`, in seconds, or null where \
         none is: `t=`, the start, a comma and the end, both always, without \
         `npt:`. Each is written to the millisecond: the double nearest its \
         product with 1000 is rounded to a whole number, a half going up, and \
         written as the whole seconds in it and, where any are left, a point \
         and the milliseconds left, in three digits without the zeros at their \
         end. Nothing is written of a span that starts below 0, whose start is \
         not before its end once both are rounded, or whose end is then past \
         9007199254740991 milliseconds.";
      read =
        [
          read "a start and an end, in seconds" "t=10,20" (found 10. ~end_:20.);
          read "a start alone goes on to the recording's end" "t=10" (found 10.);
          read "an end alone starts at 0" "t=,20" (found 0. ~end_:20.);
          read "a start of 0 alone is the whole recording" "t=0" (found 0.);
          read "`npt:` says what is so without it" "t=npt:10,20"
            (found 10. ~end_:20.);
          read "`npt:` before an end alone" "t=npt:,121.5"
            (found 0. ~end_:121.5);
          read "seconds have a fraction" "t=0.1,17.25" (found 0.1 ~end_:17.25);
          read "zeros before a number and after its fraction"
            "t=007,0000010.500" (found 7. ~end_:10.5);
          read "a point with no digit after it" "t=3." (found 3.);
          read "minutes and seconds" "t=01:30,02:00" (found 90. ~end_:120.);
          read
            "minutes and seconds alone: section 6.2.2 has this among its \
             errors, and by the grammar of 4.2.1 it is 10 minutes and 20 \
             seconds"
            "t=10:20" (found 620.);
          read "hours, minutes and seconds, and an end in seconds"
            "t=0:02:00,121.5" (found 120. ~end_:121.5);
          read "a start in seconds, and an end that has hours and a fraction"
            "t=npt:120,0:02:01.5" (found 120. ~end_:121.5);
          read "minutes and seconds with a point and no digit after it"
            "t=00:05." (found 5.);
          read "hours are any number" "t=100:00:00" (found 360000.);
          read "a start equal to its end is no part" "t=3,3" None;
          read "nor is a start after its end" "t=7,3" None;
          read "nor is an end of 0" "t=,0" None;
          read "a comma with no end after it" "t=3," None;
          read "a comma alone" "t=," None;
          read "three times" "t=3,7,9" None;
          read "a comma after two" "t=3,7," None;
          read "no time" "t=" None;
          read "`npt:` and no time" "t=npt:" None;
          read "`t` with nothing after it" "t" None;
          read "a word" "t=banana" None;
          read "a word for the end" "t=3,banana" None;
          read "a word for the start" "t=banana,7" None;
          read "a time between quotes" "t='3'" None;
          read "a dash for the comma" "t=3-7" None;
          read "a start below 0" "t=-1,3" None;
          read "a plus sign" "t=+3" None;
          read "white space before a time" "t= 3" None;
          read "white space after the comma" "t=3, 7" None;
          read "a line feed after a time" "t=3\n" None;
          read "a unit" "t=3s" None;
          read "an exponent" "t=1e1" None;
          read "a fraction with no digit before its point" "t=.5" None;
          read "digits parted by a mark" "t=1_000" None;
          read "digits of another script" "t=٣" None;
          read "`npt:` before the end too" "t=npt:3,npt:7" None;
          read "`npt:` in capitals" "t=NPT:3" None;
          read "minutes in one digit" "t=3:07" None;
          read "seconds in one digit" "t=0:03:7" None;
          read "minutes in three digits" "t=0:003:07" None;
          read "60 seconds" "t=00:60" None;
          read "60 minutes, with no hours before them" "t=60:00" None;
          read "60 minutes, with hours" "t=0:60:00" None;
          read "a fourth part before the hours" "t=1:00:00:00" None;
          read "a time in SMPTE's form" "t=smpte:0:00:03,0:00:07" None;
          read "a clock's" "t=clock:2010-10-22T07:33:56Z" None;
          read "a time too large to be a finite double"
            ("t=" ^ String.make 400 '9')
            None;
          read "the last of two" "t=7&t=3" (found 3.);
          read "the last that is one: a word after it counts for nothing"
            "t=3,7&t=banana" (found 3. ~end_:7.);
          read "nor does a reversed span after it" "t=3,7&t=7,3"
            (found 3. ~end_:7.);
          read "nor does an unknown unit before it" "t=foo:7&t=npt:3" (found 3.);
          read "names it does not read count for nothing"
            "track=audio&id=intro&u=12&t=3" (found 3.);
          read "nor do pieces that are not pairs" "&&=&=tom&jerry=&t=3&&"
            (found 3.);
          read "a name in capitals is another" "T=3,7" None;
          read "a track alone finds nothing here" "track=audio" None;
          read "nor does an id" "id=chapter-2" None;
          read "a PDF's value finds nothing in a recording"
            "page=1&viewrect=72,700,240,12" None;
          read "a `#` before it makes another name" "#t=3" None;
          read "nothing at all" "" None;
          read "an encoded name and an encoded value" "%74=%6ept%3A%310"
            (found 10.);
          read "an encoded comma" "t=3%2C7" (found 3. ~end_:7.);
          read "hexadecimal digits in lower case" "t=npt%3a3" (found 3.);
          read "an encoded `=` parts nothing" "t%3D3" None;
          read "an encoded `&` parts nothing: this is one piece, and no time"
            "t=3%26t=7" None;
          read "what is encoded twice is decoded once" "t=%2533" None;
          read "a `%` that is no encoding spoils its own piece alone"
            "id=%xy&t=3" (found 3.);
          read "one at the end of the value" "t=3&id=%" (found 3.);
          read "bytes that are no UTF-8 spoil their own piece alone"
            "id=%E4r&t=3" (found 3.);
          read "a rectangle, for the whole recording" "xywh=160,120,320,240"
            (found 0. ~region:(pixels (160, 120, 320, 240)));
          read "its unit said" "xywh=pixel:160,120,320,240"
            (found 0. ~region:(pixels (160, 120, 320, 240)));
          read "a rectangle in percent" "xywh=percent:25,25,50,50"
            (found 0. ~region:(percent (25, 25, 50, 50)));
          read "a rectangle in percent up to the picture's far edges"
            "xywh=percent:50,0,50,100"
            (found 0. ~region:(percent (50, 0, 50, 100)));
          read "a rectangle during a span" "t=10,20&xywh=160,120,320,240"
            (found 10. ~end_:20. ~region:(pixels (160, 120, 320, 240)));
          read "in either order" "xywh=160,120,320,240&t=10,20"
            (found 10. ~end_:20. ~region:(pixels (160, 120, 320, 240)));
          read "the last of two rectangles" "xywh=1,2,3,4&xywh=5,6,7,8"
            (found 0. ~region:(pixels (5, 6, 7, 8)));
          read "the last that is one" "xywh=1,2,3,4&xywh=5,6,0,8"
            (found 0. ~region:(pixels (1, 2, 3, 4)));
          read "a span is found though its rectangle is none"
            "t=10,20&xywh=1,2,0,4" (found 10. ~end_:20.);
          read "and a rectangle though its span is none" "t=20,10&xywh=1,2,3,4"
            (found 0. ~region:(pixels (1, 2, 3, 4)));
          read "a rectangle of no width" "xywh=4,5,0,3" None;
          read "of no height" "xywh=4,5,3,0" None;
          read "a word among its numbers" "xywh=4,5,abc,8" None;
          read "two numbers" "xywh=4,5" None;
          read "five" "xywh=4,5,6,7,8" None;
          read "a unit it does not have" "xywh=foo:4,5,7,8" None;
          read "a left edge outside the picture" "xywh=-4,5,7,8" None;
          read "a fraction" "xywh=4.5,5,7,8" None;
          read "white space" "xywh=4, 5, 7, 8" None;
          read "a left edge past 100 percent" "xywh=percent:400,5,6,8" None;
          read "a width past 100 percent" "xywh=percent:0,0,150,50" None;
          read "a left edge and a width that are past it together"
            "xywh=percent:60,0,50,50" None;
          read "a top edge and a height that are" "xywh=percent:0,60,50,50" None;
          read "the greatest number one has" "xywh=0,0,9007199254740991,1"
            (found 0. ~region:(pixels (0, 0, 9007199254740991, 1)));
          read "and one past it" "xywh=0,0,9007199254740992,1" None;
        ];
      written =
        [
          written "whole seconds have no point" 10. 20. (Some "t=10,20");
          written "a start of 0 is written" 0. 7. (Some "t=0,7");
          written "a fraction ends in no zero" 12.5 17. (Some "t=12.5,17");
          written "a zero within it stays" 1.05 1.5 (Some "t=1.05,1.5");
          written "hours are written in seconds" 3600.25 7200.
            (Some "t=3600.25,7200");
          written "what a player's clock adds is rounded away"
            12.500000000000002 17.000000000000004 (Some "t=12.5,17");
          written "each is rounded to the millisecond nearest it" 83.4567
            90.1234 (Some "t=83.457,90.123");
          written "a half goes up, also from an even number" 0.0625 0.1875
            (Some "t=0.063,0.188");
          written
            "a double a little below its decimal is not cut to the one before"
            1.005 1.01 (Some "t=1.005,1.01");
          written "a fraction that rounds to a whole second" 1.9996 5.
            (Some "t=2,5");
          written "a moment is no span" 10. 10. None;
          written "nor is one that ends before it starts" 20. 10. None;
          written "nor are two times in one millisecond" 10. 10.0004 None;
          written "though less than one apart, two are a span in two of them"
            10.0004 10.0006 (Some "t=10,10.001");
          written "nothing starts before the recording" (-1.) 5. None;
          written "however little before" (-0.0001) 5. None;
          written "an end within 9007199254740991 milliseconds" 0.
            9007199254740.5 (Some "t=0,9007199254740.5");
          written "and one past them" 0. 9007199254741. None;
          written "and far past them" 0. 1e300 None;
        ];
    }
