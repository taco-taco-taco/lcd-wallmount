// https://github.com/OskarLinde/scad-utils/blob/master/morphology.scad
// empty in in /Users/<user>/Documents/OpenSCAD/libraries
// NOTE: Something I realised is symmetry is more important than spatial
// efficacy.
/* [Display, as mounted: portrait (mm)] */
display_x = 111;    // width
display_y = 193;    // height
display_z = 29;     // depth, front to back
margin = 1;         // clearance added to x, y and z

/* [Borders (mm)] */
// Which side gets the wide border and cable cutout: "bottom", "top", "left", "right"
cable_side = "bottom";
wide_border = 20;    // the cable side
narrow_border = 9;   // the other three. Inserts need about 8 minimum

/* [Cable cutout (mm)] */
cable_cutout = true;      // false = no cutout
cable_cutout_length = 100; // length along the side; keep clear of the corner inserts
cable_cutout_offset = 0;  // slide it along the side from center
cable_cutout_wall = 3;    // outer wall left in place

/* [Edge slots: cable exit and cooling] */
// Which sides get a slot in the rear edge: [top, right, bottom, left]
slots = [true, true, true, true];
slot_depth = 4;       // measured from the rear face (mm)
slot_end_margin = 17; // distance from the corners (mm)

/* [Front window (mm)] */
overhang = [6, 6, 6, 6]; // cover over the display: [top, right, bottom, left]
rim_depth = 1.6;         // plastic thickness in front of the screen
rim_inset = 0;           // extra front recess for flush screens
internal_radius = 6.5;   // cavity corner radius
rim_radius = 2;          // window corner radius
xshift = 1;              // move cavity and window sideways (+ is right)
yshift = 0;              // move cavity and window up/down (+ is up)

/* [Rear threaded inserts, M3x5x4 (mm)] */
insert_hole_d = 4.7;     // loose: reduce by 0.1. Bulging/cracking: increase by 0.1
insert_length = 4;
insert_extra_depth = 2;  // room for melted plastic and screw tip
insert_chamfer_d = 5.3;  // lead-in diameter
insert_chamfer_h = 0.5;  // lead-in depth, 0 disables
insert_inset = 4;        // outer edge to insert center

/* [Drill template (mm)] */
template_hole_d = 2;
template_thickness = 0.4;
template_strip = 16;     // border width of the template

// DRILL TEMPLATE SWITCH: remove the // to render ONLY the template
//!drill_template();

/* [Hidden] */
$fn = 200;

// ---------- derived sizes, no need to edit ----------
function border(side) = cable_side == side ? wide_border : narrow_border;
cav_x = display_x + margin;
cav_y = display_y + margin;
cav_z = display_z + margin;
width = cav_x + border("left") + border("right");
height = cav_y + border("bottom") + border("top");
cav_pos = [border("left") + xshift, border("bottom") + yshift];

assert(cable_side == "top" || cable_side == "bottom" || cable_side == "left" || cable_side == "right",
    "cable_side must be top, bottom, left or right");
assert(narrow_border - max(abs(xshift), abs(yshift)) >= insert_inset + insert_hole_d/2 + 1,
    "Borders too narrow for the inserts: raise narrow_border or lower insert_inset");
echo(insert_spacing_x = width - 2*insert_inset, insert_spacing_y = height - 2*insert_inset);

module rounded_cube(x, y, z, r) {
    linear_extrude(height=z) translate([r,r,0]) offset(r=r) square([x-2*r, y-2*r]);
}

module at_inserts() {
    for (px = [insert_inset, width-insert_inset], py = [insert_inset, height-insert_inset])
        translate([px, py, 0]) children();
}

module drill_template() {
    difference() {
        rounded_cube(width, height, template_thickness, 3);
        translate([template_strip, template_strip, -1])
            cube([width-2*template_strip, height-2*template_strip, template_thickness+2]);
        at_inserts() translate([0,0,-1]) cylinder(h=template_thickness+2, d=template_hole_d);
    }
}

// Blind pocket for a heat-set insert, opening on the rear face (z=0)
module insert_hole() {
    translate([0,0,-0.01]) cylinder(h=insert_length+insert_extra_depth+0.01, d=insert_hole_d);
    if (insert_chamfer_h > 0)
        translate([0,0,-0.01]) cylinder(h=insert_chamfer_h+0.01, d1=insert_chamfer_d, d2=insert_hole_d);
}

// Recess from the cavity out into the wide border
module cable_recess() {
    reach = wide_border + 10;  // overlaps into the cavity
    len = cable_cutout_length;
    cx = cav_pos[0] + cav_x/2 + cable_cutout_offset - len/2;
    cy = cav_pos[1] + cav_y/2 + cable_cutout_offset - len/2;
    w = cable_cutout_wall;
    if (cable_side == "bottom") translate([cx, w, -1]) rounded_cube(len, reach, cav_z+1, 3);
    if (cable_side == "top")    translate([cx, height-w-reach, -1]) rounded_cube(len, reach, cav_z+1, 3);
    if (cable_side == "left")   translate([w, cy, -1]) rounded_cube(reach, len, cav_z+1, 3);
    if (cable_side == "right")  translate([width-w-reach, cy, -1]) rounded_cube(reach, len, cav_z+1, 3);
}

// Slots through the outer wall along the rear edge
module edge_slots() {
    m = slot_end_margin;
    d = max(wide_border, narrow_border) + 2;  // reaches the cavity
    if (slots[0]) translate([m, height-d, -1]) cube([width-2*m, d+1, slot_depth+1]);
    if (slots[1]) translate([width-d, m, -1]) cube([d+1, height-2*m, slot_depth+1]);
    if (slots[2]) translate([m, -1, -1]) cube([width-2*m, d+1, slot_depth+1]);
    if (slots[3]) translate([-1, m, -1]) cube([d+1, height-2*m, slot_depth+1]);
}

module mountable_bezel() {
    difference() {
        rounded_cube(width, height, cav_z + rim_depth + rim_inset, 3);
        // display cavity
        translate([cav_pos[0], cav_pos[1], -1]) rounded_cube(cav_x, cav_y, cav_z+1.001, internal_radius);
        // front recess
        translate([cav_pos[0], cav_pos[1], cav_z+rim_depth+0.001]) rounded_cube(cav_x, cav_y, 500, internal_radius);
        // window
        translate([cav_pos[0]+overhang[3], cav_pos[1]+overhang[2], -500])
            rounded_cube(cav_x-overhang[1]-overhang[3], cav_y-overhang[0]-overhang[2], 1000, rim_radius);
        if (cable_cutout) cable_recess();
        edge_slots();
        at_inserts() insert_hole();
    }
}

mountable_bezel();
