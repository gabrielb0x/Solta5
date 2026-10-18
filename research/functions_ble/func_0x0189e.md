# func_0x0189e

| | |
|---|---|
| offset in file | `0x0189e` |
| vaddr (base 0x01800000) | `0x0180189e` |
 | code size | 46 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x21600002 - other (r0)

## Calls (callees)

- 0x01802a50 (bl, outside function list)
- 0x01802cc6 (bl, outside function list)
- 0x01802cd0 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  0180189e:  push {r3, lr}                     
  018018a0:  bl #0x1802cc6                     -> 0x02cc6 (outside function list)
  018018a4:  movs r0, #0xff                    
  018018a6:  strb.w r0, [sp]                   
  018018aa:  mov r1, sp                        
  018018ac:  mov.w r0, #0x800000               
  018018b0:  bl #0x1802cd0                     -> 0x02cd0 (outside function list)
  018018b4:  cmp r0, #1                        
  018018b6:  bne #0x18018c8                    
  018018b8:  ldrb.w r3, [sp]                   
  018018bc:  movs r2, #1                       
  018018be:  movw r1, #0x2335                  
  018018c2:  ldr r0, [pc, #0x344]              
  018018c4:  bl #0x1802a50                     -> 0x02a50 (outside function list)
  018018c8:  movs r0, #0                       
  018018ca:  pop {r3, pc}                      
  ; --- literal pool @0x01c08 (1 words) - OUTSIDE function bounds ---
  01c08:  .word 0x21600002
```
