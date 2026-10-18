# func_0x01e74

| | |
|---|---|
| offset in file | `0x01e74` |
| vaddr (base 0x01800000) | `0x01801e74` |
 | code size | 66 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00201e10 — RAM (r1)
- 0x00206958 — RAM (r4)
- 0x21600003 - other (r0)

## Calls (callees)

- 0x01802d66 (bl, outside function list)
- 0x01802d70 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  01801e74:  push {r4, lr}                     
  01801e76:  ldr r4, [pc, #0x194]              (RAM)
  01801e78:  ldr r0, [r4, #4]                  
  01801e7a:  ldrb r0, [r0, #1]                 
  01801e7c:  lsls r1, r0, #0x1c                
  01801e7e:  bmi #0x1801eae                    
  01801e80:  lsls r0, r0, #0x1b                
  01801e82:  bmi #0x1801eae                    
  01801e84:  bl #0x1802d66                     -> 0x02d66 (outside function list)
  01801e88:  bl #0x1802d70                     -> 0x02d70 (outside function list)
  01801e8c:  ldr r0, [r4, #4]                  
  01801e8e:  ldrb r1, [r0, #1]                 
  01801e90:  lsls r1, r1, #0x1d                
  01801e92:  bmi #0x1801e9c                    
  01801e94:  ldr r1, [pc, #0x17c]              (RAM)
  01801e96:  ldrb r0, [r0, #5]                 
  01801e98:  strb r0, [r1]                     
  01801e9a:  pop {r4, pc}                      
  01801e9c:  ldr r0, [pc, #0x170]              
  01801e9e:  movs r2, #0                       
  01801ea0:  pop.w {r4, lr}                    
  01801ea4:  movw r1, #0x431                   
  01801ea8:  subs r0, r0, #2                   
  01801eaa:  b.w #0x1802a50                    
  01801eae:  pop.w {r4, lr}                    
  01801eb2:  b.w #0x1802d7a                    
  ; --- literal pool @0x0200c (3 words) - OUTSIDE function bounds ---
  0200c:  .word 0x00206958  ; RAM
  02010:  .word 0x21600003
  02014:  .word 0x00201e10  ; RAM
```
