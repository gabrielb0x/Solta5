# func_0x15ce0

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080015ce0) | `0x00015ce0` |
| code size | 36 B |
| region | code G |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x20000c7f — RAM (r0)
- 0x20000c84 — RAM (r0)

## Calls (callees)

- `func_0x0d878` (0x0000d878, bl)
- 0x0dd80 (bl, outside function list)
- 0x15d0a (b, outside function list)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  15ce0:  push {r4, lr}                     
  15ce2:  ldr r0, [pc, #0x28]               -> RAM
  15ce4:  ldrb r0, [r0]                     
  15ce6:  cbz r0, #0x15d04                  
  15ce8:  ldr r0, [pc, #0x24]               -> RAM
  15cea:  ldrb r0, [r0]                     
  15cec:  adds r0, r0, #1                   
  15cee:  ldr r1, [pc, #0x20]               -> RAM
  15cf0:  strb r0, [r1]                     
  15cf2:  mov r0, r1                        
  15cf4:  ldrb r0, [r0]                     
  15cf6:  cmp r0, #2                        
  15cf8:  ble #0x15d0a                      
  15cfa:  bl #0xd878                        -> func_0x0d878
  15cfe:  bl #0xdd80                        -> 0x0dd80 (outside function list)
  15d02:  b #0x15d0a                        -> 0x15d0a (outside function list)
  ; --- literal pool @0x15d0c (2 words) - OUTSIDE function bounds ---
  15d0c:  .word 0x20000c7f  ; RAM
  15d10:  .word 0x20000c84  ; RAM
```
