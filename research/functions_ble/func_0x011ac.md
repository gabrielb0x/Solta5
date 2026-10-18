# func_0x011ac

| | |
|---|---|
| offset in file | `0x011ac` |
| vaddr (base 0x01800000) | `0x018011ac` |
 | code size | 20 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x01802c80 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  018011ac:  push {r4, lr}                     
  018011ae:  mov r4, r0                        
  018011b0:  ldrb r0, [r0, #3]                 
  018011b2:  bl #0x1802c80                     -> 0x02c80 (outside function list)
  018011b6:  mov r0, r4                        
  018011b8:  pop.w {r4, lr}                    
  018011bc:  b.w #0x1802c94                    
```
