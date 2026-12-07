use std::collections::HashMap;

#[derive(Clone, Copy)]
enum ProblemType {
    Max,
    Min,
}

fn main() {
    let ptype = std::env::args().nth(1).unwrap_or_default();
    let ptype = match ptype.as_str() {
        "max" => ProblemType::Max,
        "min" => ProblemType::Min,
        _ => {
            println!("Usage: solution <min/max>");
            return;
        }
    };

    // Capture input into hashmap
    let mut counter: HashMap<u32, u32> = HashMap::new();
    let stdin = std::io::stdin().lines();
    for line in stdin {
        let Ok(line) = line else {
            println!("Failed to read line");
            return;
        };

        let line = line.parse().unwrap();
        let entry = counter.entry(line).or_insert(0);
        *entry += 1;
    }

    // Convert into a vector for sorting
    let mut counter_items: Vec<(u32, u32)> = counter.into_iter().collect();
    counter_items.sort_unstable_by(|e1, e2| match ptype {
        ProblemType::Min => e1.1.cmp(&e2.1),
        ProblemType::Max => e2.1.cmp(&e1.1),
    });

    // Product of keys
    let result = counter_items
        .into_iter()
        .take(3)
        .map(|(key, _)| key)
        .product();

    println!("{result}");
}
