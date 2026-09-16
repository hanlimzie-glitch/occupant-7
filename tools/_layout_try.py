# Clean apartment layout: 3 horizontal hallway "floors" stacked, linked by short
# vertical stair-halls at alternating ends. Rooms attach above/below each floor.
HT = 42
UHW, UHH = 150, 120
SLOT = 340       # horizontal spacing between units on a floor
FLOOR_GAP = 620  # vertical distance between floors (room+hall+room+margin)

rects = {}
def add(n, cx, cy, hw, hh): rects[n] = (cx, cy, hw, hh)
def E(r): cx, cy, hw, hh = r; return cx-hw, cx+hw, cy-hh, cy+hh

def floor_hall(name, cx, cy, hw): add(name, cx, cy, hw, HT)

def units(hall, side, names):
    px, py, phw, phh = rects[hall]
    n = len(names)
    for i, nm in enumerate(names):
        x = px + (i - (n-1)/2)*SLOT
        cy = py - phh - UHH if side == "N" else py + phh + UHH
        add(nm, x, cy, UHW, UHH)

def vlink(name, x, y_top_hall, y_bot_hall):
    # vertical hall from bottom edge of top floor hall to top edge of bottom hall
    top = y_top_hall + HT
    bot = y_bot_hall - HT
    cy = (top + bot)/2; L = (bot - top)/2
    add(name, x, cy, HT, L)

# Floor 2 (y=0)
floor_hall("H2", 0, 0, 620)
units("H2", "N", ["Unit7", "Unit6", "Unit5", "Unit4"])
units("H2", "S", ["Unit8", "Unit3", "Ward", "Gallery"])
# Floor 1 (y=FLOOR_GAP)
floor_hall("H1", 0, FLOOR_GAP, 620)
units("H1", "N", ["Unit9", "RecRoom", "Bathroom", "Laundry"])
units("H1", "S", ["Closet", "Storage", "Records", "RoofAcc"])
# Ground (y=2*FLOOR_GAP)
floor_hall("HG", 0, 2*FLOOR_GAP, 620)
units("HG", "N", ["Stairwell", "Lobby"])
units("HG", "S", ["Office", "Boiler", "Atrium"])
# vertical links (stairs) placed BEYOND the outermost units (units span ~±510
# with UHW=150 -> edges reach ~660; put links at ±820 with their own short spur)
vlink("StairA",  820, 0, FLOOR_GAP)
vlink("StairB", -820, FLOOR_GAP, 2*FLOOR_GAP)
# spur halls connecting the floor-hall end to the stair link
add("SpurA", (620+820)/2, 0, (820-620)/2, HT)               # H2 right end -> StairA
add("SpurA1", (620+820)/2, FLOOR_GAP, (820-620)/2, HT)      # StairA -> H1 right end
add("SpurB", -(620+820)/2, FLOOR_GAP, (820-620)/2, HT)      # H1 left end -> StairB
add("SpurB1", -(620+820)/2, 2*FLOOR_GAP, (820-620)/2, HT)   # StairB -> HG left end

def check():
    names = list(rects); bad = []
    for i in range(len(names)):
        for j in range(i+1, len(names)):
            a, b = names[i], names[j]
            ax0,ax1,ay0,ay1 = E(rects[a]); bx0,bx1,by0,by1 = E(rects[b])
            if min(ax1,bx1)-max(ax0,bx0) > 1 and min(ay1,by1)-max(ay0,by0) > 1:
                bad.append((a,b))
    return bad

if __name__ == "__main__":
    bad = check()
    print("rooms:", len(rects), "overlaps:", len(bad))
    for b in bad: print("  ", b)
