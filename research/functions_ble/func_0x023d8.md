# func_0x023d8

| | |
|---|---|
| offset in file | `0x023d8` |
| vaddr (base 0x01800000) | `0x018023d8` |
 | code size | 20 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x01802bae (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  018023d8:  push {r4, lr}                     
  018023da:  adds r1, #0x33                    
  018023dc:  movs r2, #6                       
  018023de:  addw r0, r1, #0x191               
  018023e2:  bl #0x1802bae                     -> 0x02bae (outside function list)
  018023e6:  cbz r0, #0x18023ec                
  018023e8:  movs r0, #0                       
  018023ea:  pop {r4, pc}                      
```
