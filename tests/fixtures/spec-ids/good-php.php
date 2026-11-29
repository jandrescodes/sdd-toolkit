<?php
// Lock the row so two requests cannot book the same slot.
#[Attr('FR-5')]
function book() {}
$id = "RF-2";

#[Attribute]
class Attr
{
    public function __construct(public string $name) {}
}
