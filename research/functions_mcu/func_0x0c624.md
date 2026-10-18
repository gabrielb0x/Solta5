# func_0x0c624

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000c624) | `0x0000c624` |
| code size | 26 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40021000 - peripheral (r2)

## Calls (callees)

- 0x0c63c (b, outside function list)

## Callers (callers / xrefs)

- `func_0x01940` (bl @0x00001946)
- `func_0x01940` (bl @0x00001966)
- `func_0x02a94` (bl @0x00002a9c)
- `func_0x02b2c` (bl @0x00002b34)
- `func_0x030a6` (bl @0x000030ac)
- `func_0x03222` (bl @0x000032fa)
- `func_0x0327a` (bl @0x000032fa)
- `func_0x032a0` (bl @0x000032fa)
- `func_0x032f4` (bl @0x000032fa)
- `func_0x10770` (bl @0x00010776)


## Disassembly

```asm
  0c624:  cbz r1, #0xc632                   
  0c626:  ldr r2, [pc, #0x18]               -> peripheral
  0c628:  ldr r2, [r2, #0x14]               
  0c62a:  orrs r2, r0                       
  0c62c:  ldr r3, [pc, #0x10]               -> peripheral
  0c62e:  str r2, [r3, #0x14]               
  0c630:  b #0xc63c                         -> 0x0c63c (outside function list)
  0c632:  ldr r2, [pc, #0xc]                -> peripheral
  0c634:  ldr r2, [r2, #0x14]               
  0c636:  bics r2, r0                       
  0c638:  ldr r3, [pc, #4]                  -> peripheral
  0c63a:  str r2, [r3, #0x14]               
  0c63c:  bx lr                             
  ; --- literal pool @0x0c640 (1 words) - OUTSIDE function bounds ---
  0c640:  .word 0x40021000  ; peripheral
```
