"""Writes the demo CSV: 500 fictional contacts across 25 fictional companies (fixed seed)."""
import csv
import random
import sys

random.seed(7)
FIRST = "Ada Ben Cy Dana Eli Fay Gus Hana Ivo Jun Kai Lena Milo Nia Omar Pia Quin Rosa Sami Tess Uma Vik Wren Xia Yuri Zoe".split()
LAST = "Park Ito Ruiz Moss Lund Okafor Shah Novak Brandt Costa Dahl Ferro Haas Kim Lopez Mori Nunez Quist Rao Sato".split()
COMPANIES = ["Bluepeak Logistics", "Northwind Analytics", "Copperline Health", "Saltmarsh Foods", "Ironleaf Robotics",
             "Brightwater Energy", "Harborview Insurance", "Quillstone Media", "Redfern Retail", "Silverbirch Software",
             "Tidewater Freight", "Oakridge Clinics", "Lumen Fintech", "Granite Payroll", "Cedarbrook Education",
             "Driftwood Travel", "Emberline Security", "Foxglove Biotech", "Glacier Data", "Hollowmere Games",
             "Juniper Telecom", "Kestrel Aviation", "Lakeshore Realty", "Marigold Hotels", "Nimbus Cloudworks"]
TITLES = ["CTO", "VP Sales", "VP Engineering", "Head of Revenue Operations", "Director of IT", "Sales Manager",
          "Engineering Manager", "Data Lead", "Account Executive", "Software Engineer", "Procurement Manager",
          "Operations Analyst", "Founder", "Marketing Specialist", "Customer Success Manager", "Intern"]

def main(path, n=500):
    with open(path, "w", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["name", "email", "company", "title"])
        for i in range(n):
            first, last, company = random.choice(FIRST), random.choice(LAST), COMPANIES[i % len(COMPANIES)]
            domain = company.split()[0].lower() + ".example"
            w.writerow([f"{first} {last}", f"{first.lower()}.{last.lower()}{i}@{domain}", company, random.choice(TITLES)])

if __name__ == "__main__":
    main(sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 500)
