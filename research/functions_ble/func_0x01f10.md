# func_0x01f10

| | |
|---|---|
| offset in file | `0x01f10` |
| vaddr (base 0x01800000) | `0x01801f10` |
 | code size | 58 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00201e10 — RAM (r1)
- 0x00206958 — RAM (r4)
- 0x21600003 - other (r0)

## Calls (callees)

- 0x01802da2 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  01801f10:  push {r4, lr}                     
  01801f12:  ldr r4, [pc, #0xf8]               (RAM)
  01801f14:  ldr r0, [r4, #4]                  
  01801f16:  ldrb r0, [r0, #1]                 
  01801f18:  lsls r0, r0, #0x19                
  01801f1a:  bmi #0x1801f42                    
  01801f1c:  bl #0x1802da2                     -> 0x02da2 (outside function list)
  01801f20:  ldr r0, [r4, #4]                  
  01801f22:  ldrb r1, [r0, #1]                 
  01801f24:  lsls r1, r1, #0x1d                
  01801f26:  bmi #0x1801f30                    
  01801f28:  ldr r1, [pc, #0xe8]               (RAM)
  01801f2a:  ldrb r0, [r0, #5]                 
  01801f2c:  strb r0, [r1, #1]                 
  01801f2e:  pop {r4, pc}                      
  01801f30:  ldr r0, [pc, #0xdc]               
  01801f32:  movs r2, #0                       
  01801f34:  pop.w {r4, lr}                    
  01801f38:  movw r1, #0x431                   
  01801f3c:  subs r0, r0, #2                   
  01801f3e:  b.w #0x1802a50                    
  01801f42:  pop.w {r4, lr}                    
  01801f46:  b.w #0x1802dac                    
  ; --- literal pool @0x0200c (3 words) - OUTSIDE function bounds ---
  0200c:  .word 0x00206958  ; RAM
  02010:  .word 0x21600003
  02014:  .word 0x00201e10  ; RAM
```
