# func_0x05b98

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080005b98) | `0x00005b98` |
| code size | 30 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40003000 - peripheral (r1)
- 0x40010818 - peripheral (r1)
- 0x40010c18 - peripheral (r1)

## Calls (callees)

- `func_0x0c20c` (0x0000c20c, bl)

## Callers (callers / xrefs)

- `func_0x11de8` (bl @0x0001203a)


## Disassembly

```asm
  05b98:  push {r4, lr}                     
  05b9a:  movw r0, #0xaaaa                  
  05b9e:  ldr r1, [pc, #0x18]               -> peripheral
  05ba0:  str r0, [r1]                      
  05ba2:  asrs r0, r1, #0xf                 
  05ba4:  ldr r1, [pc, #0x14]               -> peripheral
  05ba6:  str r0, [r1]                      
  05ba8:  movs r0, #4                       
  05baa:  ldr r1, [pc, #0x14]               -> peripheral
  05bac:  str r0, [r1]                      
  05bae:  movs r0, #3                       
  05bb0:  bl #0xc20c                        -> func_0x0c20c
  05bb4:  pop {r4, pc}                      
  ; --- literal pool @0x05bb8 (3 words) - OUTSIDE function bounds ---
  05bb8:  .word 0x40003000  ; peripheral
  05bbc:  .word 0x40010c18  ; peripheral
  05bc0:  .word 0x40010818  ; peripheral
```
