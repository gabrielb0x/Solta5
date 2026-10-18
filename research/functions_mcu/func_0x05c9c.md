# func_0x05c9c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080005c9c) | `0x00005c9c` |
| code size | 26 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x08019b14 — flash-mirror @0x19b14 (r0)
- 0x40003000 - peripheral (r1)

## Calls (callees)

- `func_0x0332c` (0x0000332c, bl)
- `func_0x0c20c` (0x0000c20c, bl)

## Callers (callers / xrefs)

- `func_0x110fc` (bl @0x00011146)


## Disassembly

```asm
  05c9c:  push {r4, lr}                     
  05c9e:  movw r0, #0xaaaa                  
  05ca2:  ldr r1, [pc, #0x14]               -> peripheral
  05ca4:  str r0, [r1]                      
  05ca6:  movs r1, #2                       
  05ca8:  ldr r0, [pc, #0x10]               -> flash-mirror @0x19b14
  05caa:  bl #0x332c                        -> func_0x0332c
  05cae:  movs r0, #1                       
  05cb0:  bl #0xc20c                        -> func_0x0c20c
  05cb4:  pop {r4, pc}                      
  ; --- literal pool @0x05cb8 (2 words) - OUTSIDE function bounds ---
  05cb8:  .word 0x40003000  ; peripheral
  05cbc:  .word 0x08019b14  ; flash-mirror @0x19b14
```
