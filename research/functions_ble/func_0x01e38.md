# func_0x01e38

| | |
|---|---|
| offset in file | `0x01e38` |
| vaddr (base 0x01800000) | `0x01801e38` |
 | code size | 60 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00200164 — RAM (r1)
- 0x00201e14 — RAM (r0)
- 0x00206958 — RAM (r0)
- 0x21600003 - other (r0)

## Calls (callees)

- 0x01802a50 (bl, outside function list)
- 0x01802d52 (bl, outside function list)
- 0x01802d5c (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  01801e38:  push {r3, lr}                     
  01801e3a:  ldr r0, [r0]                      
  01801e3c:  cbz r0, #0x1801e44                
  01801e3e:  ldr r0, [pc, #0x1c8]              (RAM)
  01801e40:  bl #0x1802d52                     -> 0x02d52 (outside function list)
  01801e44:  bl #0x1802d5c                     -> 0x02d5c (outside function list)
  01801e48:  ldr r0, [pc, #0x1c0]              (RAM)
  01801e4a:  ldr r0, [r0, #4]                  
  01801e4c:  ldrb r1, [r0, #1]                 
  01801e4e:  lsls r1, r1, #0x1d                
  01801e50:  bmi #0x1801e72                    
  01801e52:  ldr r1, [pc, #0x1b0]              (RAM)
  01801e54:  ldrb r2, [r0, #5]                 
  01801e56:  strb.w r2, [r1, #0x345]           
  01801e5a:  ldrb r2, [r0, #6]                 
  01801e5c:  strb.w r2, [r1, #0x362]           
  01801e60:  ldrb r1, [r0, #6]                 
  01801e62:  str r1, [sp]                      
  01801e64:  ldrb r3, [r0, #5]                 
  01801e66:  movs r2, #2                       
  01801e68:  movw r1, #0x432                   
  01801e6c:  ldr r0, [pc, #0x1a0]              
  01801e6e:  bl #0x1802a50                     -> 0x02a50 (outside function list)
  01801e72:  pop {r3, pc}                      
  ; --- literal pool @0x02004 (4 words) - OUTSIDE function bounds ---
  02004:  .word 0x00200164  ; RAM
  02008:  .word 0x00201e14  ; RAM
  0200c:  .word 0x00206958  ; RAM
  02010:  .word 0x21600003
```
