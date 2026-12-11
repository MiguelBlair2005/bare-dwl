/* Taken from https://github.com/djpohly/dwl/issues/466 */
#define COLOR(hex)    { ((hex >> 24) & 0xFF) / 255.0f, \
                        ((hex >> 16) & 0xFF) / 255.0f, \
                        ((hex >> 8) & 0xFF) / 255.0f, \
                        (hex & 0xFF) / 255.0f }
/* appearance */
static const int sloppyfocus               = 0;  /* focus follows mouse */
static const int bypass_surface_visibility = 0;  /* 1 means idle inhibitors will disable idle tracking even if it's surface isn't visible  */
static const unsigned int borderpx         = 2;  /* border pixel of windows */
static const char *cursor_theme            = "breeze_cursors";
static const unsigned int cursor_size      = 72;
static const unsigned int snap             = 32; /* snap pixel */
static const float rootcolor[]             = COLOR(0x000000ff);
static const float bordercolor[]           = COLOR(0x333333ff);
static const float focuscolor[]            = COLOR(0x7f1d1dff);
static const float urgentcolor[]           = COLOR(0x900000ff);
/* This conforms to the xdg-protocol. Set the alpha to zero to restore the old behavior */
static const float fullscreen_bg[]         = {0.0f, 0.0f, 0.0f, 1.0f}; /* You can also use glsl colors */

/* tagging - TAGCOUNT must be no greater than 31 */
#define TAGCOUNT (10)

/* logging */
static int log_level = WLR_ERROR;

static const Rule rules[] = {
	/* app_id             title       tags mask     isfloating   monitor */
	{ "Gimp_EXAMPLE",     NULL,       0,            1,           -1 }, /* Start on currently visible tags floating, not tiled */
	{ "firefox_EXAMPLE",  NULL,       1 << 8,       0,           -1 }, /* Start on ONLY tag "9" */
    /* default/example rule: can be changed but cannot be eliminated; at least one rule must exist */
};

/* layout(s) */
static const Layout layouts[] = {
	/* symbol     arrange function */
	{ "[]=",      tile },
	{ "><>",      NULL },    /* no layout function means floating behavior */
	{ "[M]",      monocle },
};

/* monitors */
/* (x=-1, y=-1) is reserved as an "autoconfigure" monitor position indicator
 * WARNING: negative values other than (-1, -1) cause problems with Xwayland clients due to
 * https://gitlab.freedesktop.org/xorg/xserver/-/issues/899 */
static const MonitorRule monrules[] = {
   /* name        mfact  nmaster scale layout       rotate/reflect                x    y
    * example of a HiDPI laptop monitor:
    { "eDP-1",    0.5f,  1,      2,    &layouts[0], WL_OUTPUT_TRANSFORM_NORMAL,   -1,  -1 }, */
	{ "eDP-1",    0.55f, 1,      1.5,  &layouts[2], WL_OUTPUT_TRANSFORM_NORMAL,   -1,  -1 },
	{ NULL,       0.55f, 1,      1,    &layouts[2], WL_OUTPUT_TRANSFORM_NORMAL,   -1,  -1 },
	/* default monitor rule: can be changed but cannot be eliminated; at least one monitor rule must exist */
};

/* keyboard */
static const struct xkb_rule_names xkb_rules = {
	/* can specify fields: rules, model, layout, variant, options */
	/* example:
	.options = "ctrl:nocaps",
	*/
	.options = NULL,
};

static const int repeat_rate = 25;
static const int repeat_delay = 600;

/* Trackpad */
static const int tap_to_click = 1;
static const int tap_and_drag = 1;
static const int drag_lock = 1;
static const int natural_scrolling = 0;
static const int disable_while_typing = 1;
static const int left_handed = 0;
static const int middle_button_emulation = 0;
/* You can choose between:
LIBINPUT_CONFIG_SCROLL_NO_SCROLL
LIBINPUT_CONFIG_SCROLL_2FG
LIBINPUT_CONFIG_SCROLL_EDGE
LIBINPUT_CONFIG_SCROLL_ON_BUTTON_DOWN
*/
static const enum libinput_config_scroll_method scroll_method = LIBINPUT_CONFIG_SCROLL_2FG;

/* You can choose between:
LIBINPUT_CONFIG_CLICK_METHOD_NONE
LIBINPUT_CONFIG_CLICK_METHOD_BUTTON_AREAS
LIBINPUT_CONFIG_CLICK_METHOD_CLICKFINGER
*/
static const enum libinput_config_click_method click_method = LIBINPUT_CONFIG_CLICK_METHOD_BUTTON_AREAS;

/* You can choose between:
LIBINPUT_CONFIG_SEND_EVENTS_ENABLED
LIBINPUT_CONFIG_SEND_EVENTS_DISABLED
LIBINPUT_CONFIG_SEND_EVENTS_DISABLED_ON_EXTERNAL_MOUSE
*/
static const uint32_t send_events_mode = LIBINPUT_CONFIG_SEND_EVENTS_ENABLED;

/* You can choose between:
LIBINPUT_CONFIG_ACCEL_PROFILE_FLAT
LIBINPUT_CONFIG_ACCEL_PROFILE_ADAPTIVE
*/
static const enum libinput_config_accel_profile accel_profile = LIBINPUT_CONFIG_ACCEL_PROFILE_ADAPTIVE;
static const double accel_speed = 0.5;

/* You can choose between:
LIBINPUT_CONFIG_TAP_MAP_LRM -- 1/2/3 finger tap maps to left/right/middle
LIBINPUT_CONFIG_TAP_MAP_LMR -- 1/2/3 finger tap maps to left/middle/right
*/
static const enum libinput_config_tap_button_map button_map = LIBINPUT_CONFIG_TAP_MAP_LRM;

/* If you want to use the windows key for MODKEY, use WLR_MODIFIER_LOGO */
#define MODKEY WLR_MODIFIER_LOGO

#define TAGKEYS(KEY,TAG) \
	{ MODKEY,                    KEY,            view,            {.ui = 1 << TAG} }, \
	{ MODKEY|WLR_MODIFIER_CTRL,  KEY,            toggleview,      {.ui = 1 << TAG} }, \
	{ MODKEY|WLR_MODIFIER_SHIFT, KEY,            tag,             {.ui = 1 << TAG} }, \
	{ MODKEY|WLR_MODIFIER_CTRL|WLR_MODIFIER_SHIFT,KEY,toggletag,  {.ui = 1 << TAG} }

/* helper for spawning shell commands in the pre dwm-5.0 fashion */
#define SHCMD(cmd) { .v = (const char*[]){ "/bin/sh", "-c", cmd, NULL } }

/* commands */
static const char *termcmd[] = { "foot", NULL };
static const char *menucmd[] = { "bemenu-run", "-i", "-c", "-l", "15", "-W", "0.3", "--fn", "Noto Sans Mono 14", "-B", "2", "-R", "0", "--bdr", "#a89984", "--tb", "#32302f", "--tf", "#fbf1c7", "--nb", "#32302f", "--nf", "#ebdbb2", "--sb", "#665c54", "--sf", "#fbf1c7", "--hf", "#fabd2f", "--fbf", "#fabd2f", NULL };
static const char *clipcmd[] = { "/home/miguel/.local/bin/clip-bemenu-paste", NULL };
static const char *thunarcmd[] = { "thunar", NULL };
static const char *ocrcmd[] = { "/home/miguel/.local/bin/screenshot-ocr", NULL };
static const char *handycmd[] = { "handy", "--toggle-transcription", NULL };
static const char *handypostcmd[] = { "handy", "--toggle-post-process", NULL };
static const int tap_super_launcher = 1;
static const char *taplaunchcmd[] = { "bemenu-run", "-i", "-c", "-l", "15", "-W", "0.3", "--fn", "Noto Sans Mono 14", "-B", "2", "-R", "0", "--bdr", "#a89984", "--tb", "#32302f", "--tf", "#fbf1c7", "--nb", "#32302f", "--nf", "#ebdbb2", "--sb", "#665c54", "--sf", "#fbf1c7", "--hf", "#fabd2f", "--fbf", "#fabd2f", NULL };

#include "shiftview.c"

static const Key keys[] = {
	/* modifier                  key                  function          argument */
	{ MODKEY,                    XKB_KEY_p,           spawn,            {.v = menucmd} },
	{ MODKEY|WLR_MODIFIER_SHIFT, XKB_KEY_Return,      spawn,            {.v = termcmd} },
	{ MODKEY,                    XKB_KEY_b,           togglebar,        {0} },
	{ MODKEY,                    XKB_KEY_j,           focusstack,       {.i = +1} },
	{ MODKEY,                    XKB_KEY_k,           focusstack,       {.i = -1} },
	{ MODKEY,                    XKB_KEY_i,           incnmaster,       {.i = +1} },
	{ MODKEY,                    XKB_KEY_d,           spawn,            {.v = menucmd} },
	{ MODKEY,                    XKB_KEY_h,           setmfact,         {.f = -0.05f} },
	{ MODKEY,                    XKB_KEY_l,           setmfact,         {.f = +0.05f} },
	{ MODKEY,                    XKB_KEY_Return,      spawn,            {.v = termcmd} },
	{ MODKEY|WLR_MODIFIER_CTRL,  XKB_KEY_Return,      zoom,             {0} },
	{ MODKEY,                    XKB_KEY_Tab,         shiftview,        {.i = +1} },
	{ MODKEY|WLR_MODIFIER_SHIFT, XKB_KEY_q,           killclient,       {0} },
	{ MODKEY,                    XKB_KEY_t,           setlayout,        {.v = &layouts[0]} },
	{ MODKEY,                    XKB_KEY_f,           setlayout,        {.v = &layouts[1]} },
	{ MODKEY,                    XKB_KEY_m,           setlayout,        {.v = &layouts[2]} },
	{ MODKEY,                    XKB_KEY_space,       setlayout,        {0} },
	{ MODKEY|WLR_MODIFIER_SHIFT, XKB_KEY_space,       togglefloating,   {0} },
	{ MODKEY,                    XKB_KEY_e,           spawn,            {.v = thunarcmd} },
	{ MODKEY,                    XKB_KEY_comma,       focusmon,         {.i = WLR_DIRECTION_LEFT} },
	{ MODKEY,                    XKB_KEY_period,      focusmon,         {.i = WLR_DIRECTION_RIGHT} },
	{ MODKEY|WLR_MODIFIER_SHIFT, XKB_KEY_comma,       tagmon,           {.i = WLR_DIRECTION_LEFT} },
	{ MODKEY|WLR_MODIFIER_SHIFT, XKB_KEY_period,      tagmon,           {.i = WLR_DIRECTION_RIGHT} },
	TAGKEYS(                     XKB_KEY_1,           0),
	TAGKEYS(                     XKB_KEY_2,           1),
	TAGKEYS(                     XKB_KEY_3,           2),
	TAGKEYS(                     XKB_KEY_4,           3),
	TAGKEYS(                     XKB_KEY_5,           4),
	TAGKEYS(                     XKB_KEY_6,           5),
	TAGKEYS(                     XKB_KEY_7,           6),
	TAGKEYS(                     XKB_KEY_8,           7),
	TAGKEYS(                     XKB_KEY_9,           8),
	TAGKEYS(                     XKB_KEY_0,           9),
	{ MODKEY|WLR_MODIFIER_SHIFT, XKB_KEY_ISO_Left_Tab, shiftview,       {.i = -1} },
	{ WLR_MODIFIER_ALT,          XKB_KEY_Tab,        focusstack,      {.i = +1} },
	{ WLR_MODIFIER_ALT|WLR_MODIFIER_SHIFT, XKB_KEY_ISO_Left_Tab, focusstack, {.i = -1} },
	{ WLR_MODIFIER_ALT,          XKB_KEY_t,          spawn,           {.v = termcmd} },
	{ WLR_MODIFIER_ALT,          XKB_KEY_F4,         killclient,      {0} },
	{ MODKEY,                    XKB_KEY_Up,         togglefullscreen,{0} },
	{ MODKEY|WLR_MODIFIER_CTRL,  XKB_KEY_h,          focusdir,        {.ui = 0} },
	{ MODKEY|WLR_MODIFIER_CTRL,  XKB_KEY_l,          focusdir,        {.ui = 1} },
	{ MODKEY|WLR_MODIFIER_CTRL,  XKB_KEY_k,          focusdir,        {.ui = 2} },
	{ MODKEY|WLR_MODIFIER_CTRL,  XKB_KEY_j,          focusdir,        {.ui = 3} },
	{ MODKEY,                    XKB_KEY_Left,       focusdir,        {.ui = 0} },
	{ MODKEY,                    XKB_KEY_Right,      focusdir,        {.ui = 1} },
	{ MODKEY|WLR_MODIFIER_SHIFT, XKB_KEY_j,          movestack,       {.i = +1} },
	{ MODKEY|WLR_MODIFIER_SHIFT, XKB_KEY_k,          movestack,       {.i = -1} },
	{ MODKEY,                    XKB_KEY_v,          spawn,           {.v = clipcmd} },
	{ WLR_MODIFIER_ALT,          XKB_KEY_v,          spawn,           {.v = clipcmd} },
	{ MODKEY|WLR_MODIFIER_SHIFT, XKB_KEY_s,          spawn,           SHCMD("grim -g \"$(slurp)\" - | wl-copy --type image/png") },
	{ MODKEY|WLR_MODIFIER_SHIFT, XKB_KEY_o,          spawn,           {.v = ocrcmd} },
	{ MODKEY,                    XKB_KEY_s,          setlayout,       {.v = &layouts[0]} },
	{ 0,                         XKB_KEY_F1,         spawn,           SHCMD("pkill wlsunset || wlsunset -t 1000 -T 1001") },
	{ 0,                         XKB_KEY_F5,         spawn,           SHCMD("brightnessctl set 5%-") },
	{ 0,                         XKB_KEY_F6,         spawn,           SHCMD("brightnessctl set 5%+") },
	{ 0,                         XKB_KEY_F8,         spawn,           SHCMD("/home/miguel/.local/bin/volume-helper --limit 100 --decrease 5") },
	{ 0,                         XKB_KEY_F9,         spawn,           SHCMD("/home/miguel/.local/bin/volume-helper --limit 100 --increase 5") },
	{ WLR_MODIFIER_CTRL,         XKB_KEY_space,      spawn,           {.v = handycmd} },
	{ WLR_MODIFIER_CTRL|WLR_MODIFIER_SHIFT, XKB_KEY_space, spawn,     {.v = handypostcmd} },
	{ WLR_MODIFIER_CTRL|WLR_MODIFIER_ALT, XKB_KEY_Delete, spawn,      SHCMD("swaynag -t warning -m 'Power menu' -B 'Lock' 'swaylock' -B 'Logout' 'pkill -x dwl' -B 'Suspend' 'systemctl suspend' -B 'Reboot' 'systemctl reboot' -B 'Shutdown' 'systemctl poweroff'") },
	{ MODKEY|WLR_MODIFIER_SHIFT, XKB_KEY_e,          spawn,           SHCMD("swaynag -t warning -m 'You pressed the exit shortcut. Do you really want to exit dwl?' -B 'Yes, exit dwl' 'pkill -x dwl'") },
	{ 0,                         XKB_KEY_XF86MonBrightnessDown, spawn, SHCMD("brightnessctl -q set 5%-") },
	{ 0,                         XKB_KEY_XF86MonBrightnessUp, spawn,   SHCMD("brightnessctl -q set +5%") },
	{ 0,                         XKB_KEY_XF86AudioRaiseVolume, spawn, SHCMD("/home/miguel/.local/bin/volume-helper --limit 100 --increase 5") },
	{ 0,                         XKB_KEY_XF86AudioLowerVolume, spawn, SHCMD("/home/miguel/.local/bin/volume-helper --limit 100 --decrease 5") },
	{ 0,                         XKB_KEY_XF86AudioMute,      spawn,    SHCMD("pactl set-sink-mute @DEFAULT_SINK@ toggle") },
	{ 0,                         XKB_KEY_XF86AudioMicMute,   spawn,    SHCMD("pactl set-source-mute @DEFAULT_SOURCE@ toggle") },
	{ 0,                         XKB_KEY_XF86AudioPlay,      spawn,    SHCMD("playerctl play-pause") },
	{ 0,                         XKB_KEY_XF86AudioStop,      spawn,    SHCMD("playerctl stop") },
	{ 0,                         XKB_KEY_XF86AudioPause,     spawn,    SHCMD("playerctl pause") },
	{ 0,                         XKB_KEY_XF86AudioNext,      spawn,    SHCMD("playerctl next") },
	{ 0,                         XKB_KEY_XF86AudioPrev,      spawn,    SHCMD("playerctl previous") },
	{ 0,                         XKB_KEY_XF86AudioForward,   spawn,    SHCMD("playerctl position +10") },
	{ 0,                         XKB_KEY_XF86AudioRewind,    spawn,    SHCMD("playerctl position -10") },
	{ 0,                         XKB_KEY_Print,              spawn,    SHCMD("mkdir -p ~/Pictures/Screenshots && grim ~/Pictures/Screenshots/$(date +%Y-%m-%d_%H-%M-%S).png") },
	{ WLR_MODIFIER_CTRL,         XKB_KEY_Print,              spawn,    SHCMD("mkdir -p ~/Pictures/Screenshots && grim -g \"$(slurp)\" ~/Pictures/Screenshots/$(date +%Y-%m-%d_%H-%M-%S).png") },
	{ MODKEY|WLR_MODIFIER_CTRL|WLR_MODIFIER_SHIFT, XKB_KEY_q, quit,          {0} },

	/* Ctrl-Alt-Backspace and Ctrl-Alt-Fx used to be handled by X server */
	{ WLR_MODIFIER_CTRL|WLR_MODIFIER_ALT,XKB_KEY_BackSpace, quit, {0} },
	/* Ctrl-Alt-Fx is used to switch to another VT, if you don't know what a VT is
	 * do not remove them.
	 */
#define CHVT(n) { WLR_MODIFIER_CTRL|WLR_MODIFIER_ALT,XKB_KEY_F##n, chvt, {.ui = (n)} }
	CHVT(1), CHVT(2), CHVT(3), CHVT(4), CHVT(5), CHVT(6),
	CHVT(7), CHVT(8), CHVT(9), CHVT(10), CHVT(11), CHVT(12),
};

static const Button buttons[] = {
	{ MODKEY, BTN_LEFT,   moveresize,     {.ui = CurMove} },
	{ MODKEY, BTN_MIDDLE, togglefloating, {0} },
	{ MODKEY, BTN_RIGHT,  moveresize,     {.ui = CurResize} },
};

static const Axis axes[] = {
	{ MODKEY, AxisUp,   spawn, SHCMD("volume-up_EXAMPLE") },
	{ MODKEY, AxisDown, spawn, SHCMD("volume-down_EXAMPLE") },
};
