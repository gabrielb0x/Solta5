# func_0x0c984

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000c984) | `0x0000c984` |
| code size | 30 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x20000098 — RAM (r0)

## Calls (callees)

- `func_0x08a90` (0x00008a90, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  0c984:  push {r2, r3, r4, lr}             
  0c986:  mov r4, r0                        
  0c988:  mov r0, sp                        
  0c98a:  bl #0x8a90                        -> func_0x08a90
  0c98e:  ldr r0, [pc, #0x14]               -> RAM
  0c990:  ldr r1, [sp]                      
  0c992:  str r1, [r0]                      
  0c994:  ldrh.w r1, [sp, #4]               
  0c998:  strh r1, [r0, #4]                 
  0c99a:  ldrb.w r1, [sp, #6]               
  0c99e:  strb r1, [r0, #6]                 
  0c9a0:  pop {r2, r3, r4, pc}              
  ; --- literal pool @0x0c9a4 (1 words) - OUTSIDE function bounds ---
  0c9a4:  .word 0x20000098  ; RAM
```
