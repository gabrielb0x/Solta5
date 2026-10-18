# func_0x02a6c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080002a6c) | `0x00002a6c` |
| code size | 28 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x0801a7d0 — flash-mirror @0x1a7d0 (r1)
- 0x0801a7ec — flash-mirror @0x1a7ec (r1)
- 0x0801a808 — flash-mirror @0x1a808 (r1)

## Calls (callees)

- 0x04e50 (bl, outside function list)
- `func_0x1302c` (0x0001302c, bl)

## Callers (callers / xrefs)

- `func_0x049b8` (bl @0x000049d8)


## Disassembly

```asm
  02a6c:  push {r4, lr}                     
  02a6e:  ldr r1, [pc, #0x18]               -> flash-mirror @0x1a7d0
  02a70:  ldr r0, [r1, #8]                  
  02a72:  bl #0x1302c                       -> func_0x1302c
  02a76:  ldr r1, [pc, #0x14]               -> flash-mirror @0x1a808
  02a78:  ldr r0, [r1, #0x10]               
  02a7a:  bl #0x4e50                        -> 0x04e50 (outside function list)
  02a7e:  ldr r1, [pc, #0x10]               -> flash-mirror @0x1a7ec
  02a80:  ldr r0, [r1, #0x10]               
  02a82:  bl #0x4e50                        -> 0x04e50 (outside function list)
  02a86:  pop {r4, pc}                      
  ; --- literal pool @0x02a88 (3 words) - OUTSIDE function bounds ---
  02a88:  .word 0x0801a7d0  ; flash-mirror @0x1a7d0
  02a8c:  .word 0x0801a808  ; flash-mirror @0x1a808
  02a90:  .word 0x0801a7ec  ; flash-mirror @0x1a7ec
```
